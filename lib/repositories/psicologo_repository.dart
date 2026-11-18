import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_config.dart';
import '../core/join_reader.dart';
import '../core/supabase_client.dart';
import '../models/alerta.dart';
import '../models/analisis_ia.dart';
import '../models/cita.dart';
import '../models/ficha_clinica.dart';
import '../models/mensaje_chat.dart';
import '../models/perfil_psicologo.dart';
import '../models/tarea.dart';
import 'psicologo_data_source.dart';

/// Lecturas de la agenda del psicologo.
///
/// Primera pieza de la capa de datos: solo consultas, sin escritura.
class PsicologoRepository implements PsicologoDataSource {
  PsicologoRepository({SupabaseClient? cliente})
      : _clienteExterno = cliente;

  final SupabaseClient? _clienteExterno;

  Future<SupabaseClient> get _cliente async =>
      _clienteExterno ?? AppSupabase.instance();

  /// Identificador del psicologo del panel.
  ///
  /// Intenta primero el RPC `mi_psicologo_id()`, que es el camino correcto y
  /// ya respeta RLS. Sin sesion autenticada el RPC devuelve `null`, y ahi se
  /// cae al id de configuracion, que solo sirve para desarrollo.
  ///
  /// Lanza [RepositoryException] si no hay ninguna de las dos fuentes.
  @override
  Future<int> idPsicologo() async {
    final cliente = await _cliente;
    try {
      // La funcion devuelve `integer`, asi que PostgREST entrega un int plano,
      // no un mapa con la clave de la funcion.
      final valor = await cliente.rpc('mi_psicologo_id');
      if (valor is int) return valor;
    } on PostgrestException {
      // Sin sesion el RPC falla. No es un error todavia: se intenta el
      // respaldo de abajo.
    }

    final demo = int.tryParse(AppConfig.idPsicologoDemo);
    if (demo != null && demo > 0) return demo;

    throw const RepositoryException(
      'No hay sesion de psicologo y no se configuro ID_PSICOLOGO en el .env.',
    );
  }

  /// Nombre y datos publicos del psicologo.
  ///
  /// El nombre no esta en `psicologo`: vive en `usuario`. Las dos tablas
  /// comparten clave (FK `psicologo_id_psicologo_fkey`), asi que el nombre se
  /// pide con un join de **un** salto: `psicologo -> usuario`.
  ///
  /// La RLS de `usuario` deja leer la fila propia, asi que este SELECT
  /// devuelve el nombre del psicologo que esta conectado y nada mas. Esa misma
  /// politica es la que impide ver el nombre de los pacientes.
  ///
  /// Las cuatro columnas de la migracion 13 (`titulo_profesional`,
  /// `numero_colegiatura`, `telefono`, `enfoques`) se piden siempre: la
  /// pantalla de perfil las edita, y si la migracion no estuviera aplicada el
  /// error saldria aqui, no en mitad de un formulario.
  /// Las credenciales profesionales se piden aparte, a `solicitud_psicologo`:
  /// la migracion 14 las saco de `psicologo` porque esa tabla se lee entera y
  /// un telefono o una colegiatura ahi quedaban visibles para cualquier
  /// cuenta autenticada.
  @override
  Future<PerfilPsicologo> perfil(int idPsicologo) async {
    final cliente = await _cliente;

// `maybeSingle` se resuelve fuera del envoltorio de `_enviar` porque su
      // tipo es `Future<Map?>` y no `Future<List<Map>>`. El try/catch repite
      // la traduccion de errores a proposito: asi el perfil falla con el mismo
      // `RepositoryException` que la agenda, en vez de soltarse un
      // `PostgrestException` crudo.
    Map<String, dynamic>? datos;
    try {
      datos = await cliente
          .from('psicologo')
          .select(
            'id_psicologo, es_independiente, tarifa_base, '
            'usuario!psicologo_id_psicologo_fkey(nombre, email)',
          )
          .eq('id_psicologo', idPsicologo)
          .maybeSingle();
    } on AppConfigException catch (e) {
      throw RepositoryException(e.message, esRed: true);
    } on PostgrestException catch (e) {
      throw RepositoryException(
        'No se pudo leer el perfil (${e.code ?? 'sin codigo'}).',
        esRed: e.code == 'PGRST301' || e.message.contains('JWT'),
      );
    }

    if (datos == null) {
      throw const RepositoryException(
        'No se encontro el perfil de este psicologo.',
      );
    }

    // La foto es opcional y vive en `usuario.avatar_url` (migracion 16). Se
    // pide aparte para que el perfil abra igual si la migracion no esta
    // aplicada: PostgREST responde 42703 y aqui se absorbe.
    String? fotoUrl;
    try {
      final fila = await cliente
          .from('usuario')
          .select('avatar_url')
          .eq('id_usuario', idPsicologo)
          .maybeSingle();
      fotoUrl = _urlFoto(cliente, fila?['avatar_url'] as String?);
    } catch (_) {
      fotoUrl = null;
    }

    // La ficha es opcional: las cuentas creadas antes de la migracion 14 no
    // tienen fila. Que falte no puede tumbar el perfil, asi que el error se
    // absorbe y la pantalla muestra la seccion vacia.
    Map<String, dynamic>? solicitud;
    try {
      solicitud = await cliente
          .from('solicitud_psicologo')
          .select(
            'titulo_profesional, numero_colegiatura, telefono, enfoques, estado',
          )
          .eq('id_usuario', idPsicologo)
          .maybeSingle();
    } catch (_) {
      solicitud = null;
    }

    return PerfilPsicologo.desdeFila(
      aFilasPlanas([datos])[0],
      solicitud: solicitud,
      fotoUrl: fotoUrl,
    );
  }

  /// Arma la URL publica de una foto guardada como ruta.
  ///
  /// Una fila antigua podria tener la URL completa; se respeta tal cual.
  static String? _urlFoto(SupabaseClient cliente, String? ruta) {
    final limpia = ruta?.trim() ?? '';
    if (limpia.isEmpty) return null;
    if (limpia.startsWith('http')) return limpia;
    return cliente.storage.from('avatares').getPublicUrl(limpia);
  }

  /// Sube la foto a Storage y la deja como avatar de la cuenta.
  ///
  /// La ruta lleva sello de tiempo (`{uid}/avatar-<ms>.<ext>`) en vez de un
  /// nombre fijo: el bucket es publico y se sirve con cache larga, asi que
  /// reutilizar el nombre dejaria la foto vieja en la cache del navegador.
  @override
  Future<String> actualizarAvatar(
    int idPsicologo, {
    required List<int> bytes,
    required String extension,
  }) async {
    final cliente = await _cliente;
    final authId = cliente.auth.currentUser?.id;
    if (authId == null) {
      throw const RepositoryException('Inicia sesion para cambiar la foto.');
    }

    // Ruta anterior: se borra despues de que la nueva quede guardada.
    String? anterior;
    try {
      final fila = await cliente
          .from('usuario')
          .select('avatar_url')
          .eq('id_usuario', idPsicologo)
          .maybeSingle();
      anterior = (fila?['avatar_url'] as String?)?.trim();
    } catch (_) {
      anterior = null;
    }

    final ruta = '$authId/avatar-${DateTime.now().millisecondsSinceEpoch}'
        '.$extension';
    final storage = cliente.storage.from('avatares');

    try {
      await storage.uploadBinary(
        ruta,
        Uint8List.fromList(bytes),
        fileOptions: FileOptions(
          contentType: 'image/$extension',
          cacheControl: '31536000',
        ),
      );
    } on StorageException catch (e) {
      // 404 = bucket inexistente: falta la migracion 16.
      if (e.statusCode == '404') {
        throw const RepositoryException(
          'Falta preparar el almacenamiento de fotos (migracion 16).',
        );
      }
      throw RepositoryException(
        'No se pudo subir la foto (${e.statusCode ?? 'sin codigo'}).',
        esRed: e.statusCode == '408' || e.statusCode == '504',
      );
    }

    try {
      final filas = await cliente
          .from('usuario')
          .update(<String, dynamic>{'avatar_url': ruta})
          .eq('id_usuario', idPsicologo)
          .select('id_usuario');
      if (filas.isEmpty) {
        throw const RepositoryException(
          'No se pudo guardar la foto: la cuenta no tiene permiso sobre esa '
          'fila.',
        );
      }
    } on PostgrestException catch (e) {
      if (e.code == '42703') {
        throw const RepositoryException(
          'Falta la columna de la foto (migracion 16).',
        );
      }
      throw RepositoryException(
        'No se pudo guardar la foto (${e.code ?? 'sin codigo'}).',
        esRed: e.code == 'PGRST301' || e.message.contains('JWT'),
      );
    }

    if (anterior != null &&
        anterior.isNotEmpty &&
        !anterior.startsWith('http')) {
      // Si el borrado falla queda un archivo huerfano; no es motivo para
      // decirle a la persona que su foto no se guardo.
      try {
        await storage.remove(<String>[anterior]);
      } catch (_) {}
    }

    return storage.getPublicUrl(ruta);
  }

  /// Guarda el nombre visible del psicologo.
  ///
  /// Un solo UPDATE sobre `usuario`. Las credenciales no se tocan aqui: la
  /// politica `solicitud_update` deja ese UPDATE solo al administrador, que es
  /// justamente lo que convierte la colegiatura en un dato verificado.
  @override
  Future<void> actualizarNombre(int idPsicologo, String nombre) async {
    final cliente = await _cliente;
    try {
      // `select` despues del update: si la RLS no deja tocar la fila,
      // PostgREST responde 200 con cero filas y sin error.
      final filas = await cliente
          .from('usuario')
          .update(<String, dynamic>{'nombre': nombre.trim()})
          .eq('id_usuario', idPsicologo)
          .select('id_usuario');
      if (filas.isEmpty) {
        throw const RepositoryException(
          'No se pudo guardar tu nombre: la cuenta no tiene permiso sobre esa '
          'fila.',
        );
      }
    } on AppConfigException catch (e) {
      throw RepositoryException(e.message, esRed: true);
    } on PostgrestException catch (e) {
      throw RepositoryException(
        'No se pudo guardar el perfil (${e.code ?? 'sin codigo'}).',
        esRed: e.code == 'PGRST301' || e.message.contains('JWT'),
      );
    }
  }

  /// Agenda de un psicologo, de la mas antigua a la mas reciente.
  ///
  /// El nombre del paciente va por un join de DOS saltos:
  /// `cita -> paciente -> usuario`. No se puede pedir directo porque
  /// `cita.id_paciente` apunta a `paciente`, no a `usuario`. Ver
  /// [join_reader] para el detalle de por que PostgREST exige el anidamiento.
  ///
  /// Cuando `soloPendientes` es `true`, filtra los estados que ocupan horario
  /// (`PENDIENTE`, `CONFIRMADA`). `CANCELADA` y `COMPLETADA` quedan fuera, que
  /// es el mismo criterio del indice unico parcial `uq_cita_slot`.
  ///
  /// El id del psicologo NO se toma de la sesion a proposito: se recibe como
  /// parametro. `mi_psicologo_id()` existe en la base, pero acopla el
  /// repositorio a que haya sesion activa, y esta capa se quiere poder probar
  /// sin login.
  @override
  Future<List<Cita>> agenda(
    int idPsicologo, {
    bool soloPendientes = false,
    DateTime? desde,
    DateTime? hasta,
    int limite = 100,
  }) async {
    final cliente = await _cliente;
    var consulta = cliente
        .from('cita')
        .select(
          'id_cita, id_paciente, id_psicologo, fecha_hora, estado_cita, '
          'modalidad, motivo_consulta, '
          'paciente!cita_id_paciente_fkey('
          'usuario!paciente_id_paciente_fkey(nombre))',
        )
        .eq('id_psicologo', idPsicologo);

    if (soloPendientes) {
      consulta = consulta.inFilter('estado_cita', ['PENDIENTE', 'CONFIRMADA']);
    }
    if (desde != null) {
      consulta =
          consulta.gte('fecha_hora', desde.toUtc().toIso8601String());
    }
    if (hasta != null) {
      consulta = consulta.lt('fecha_hora', hasta.toUtc().toIso8601String());
    }

    final datos = await _enviar(() => consulta
        .order('fecha_hora', ascending: true)
        .limit(limite));

    return aFilasPlanas(datos).map(Cita.desdeFila).toList(growable: false);
  }

  /// Cambia el estado de una cita: confirmar, completar o cancelar.
  ///
  /// `select` despues del update: si la RLS no deja tocar la fila, PostgREST
  /// responde 200 con cero filas y sin error, y la app diria "confirmada"
  /// mientras la cita sigue pendiente.
  @override
  Future<void> cambiarEstadoCita(int idCita, EstadoCita estado) async {
    final cliente = await _cliente;
    try {
      final filas = await cliente
          .from('cita')
          .update({'estado_cita': estado.valorBase})
          .eq('id_cita', idCita)
          .select('id_cita');
      if (filas.isEmpty) {
        throw const RepositoryException(
          'No se pudo actualizar la cita: la cuenta no tiene permiso sobre ella.',
        );
      }
    } on AppConfigException catch (e) {
      throw RepositoryException(e.message, esRed: true);
    } on PostgrestException catch (e) {
      throw RepositoryException(
        'No se pudo actualizar la cita (${e.code ?? 'sin codigo'}).',
        esRed: e.code == 'PGRST301' || e.message.contains('JWT'),
      );
    }
  }

  /// Ficha clinica de la cita, o `null` si no existe.
  ///
  /// `maybeSingle` fuera de `_enviar` porque su tipo es `Future<Map?>` y no
  /// `Future<List<Map>>`. Un error de columna faltante (42703) se propaga:
  /// significa que la migracion 18 no esta aplicada y el usuario tiene que
  /// saberlo, no ver una ficha vacia que parece un bug de guardado.
  @override
  Future<FichaClinica?> fichaDeCita(int idCita) async {
    final cliente = await _cliente;
    Map<String, dynamic>? fila;
    try {
      fila = await cliente
          .from('nota_clinica')
          .select(
            'id_cita, formato, secciones, notas, diagnostico_definitivo, '
            'plan_terapeutico, actualizado_en',
          )
          .eq('id_cita', idCita)
          .maybeSingle();
    } on AppConfigException catch (e) {
      throw RepositoryException(e.message, esRed: true);
    } on PostgrestException catch (e) {
      throw RepositoryException(
        e.code == '42P01'
            ? 'Falta la tabla de la ficha clinica (migracion 18).'
            : e.code == '42703'
                ? 'Falta la migracion 20 de la ficha (formato y secciones).'
                : 'No se pudo leer la ficha clinica (${e.code ?? 'sin codigo'}).',
        esRed: e.code == 'PGRST301' || e.message.contains('JWT'),
      );
    }
    return fila == null ? null : FichaClinica.desdeFila(fila);
  }

  /// Crea o actualiza la ficha de una cita.
  ///
  /// `upsert` sobre `id_cita` (columna unica): la primera vez inserta, las
  /// siguientes actualizan. El `select` distingue "guardado" de "la RLS dejo
  /// el write en cero filas".
  @override
  Future<void> guardarFicha(FichaClinica ficha) async {
    final cliente = await _cliente;
    try {
      final filas = await cliente
          .from('nota_clinica')
          .upsert(
            {
              'id_cita': ficha.idCita,
              'formato': ficha.formato.codigo,
              'secciones': ficha.secciones,
              'actualizado_en': DateTime.now().toUtc().toIso8601String(),
            },
            onConflict: 'id_cita',
          )
          .select('id_cita');
      if (filas.isEmpty) {
        throw const RepositoryException(
          'No se pudo guardar la ficha: la cuenta no tiene permiso sobre esa '
          'cita.',
        );
      }
    } on AppConfigException catch (e) {
      throw RepositoryException(e.message, esRed: true);
    } on PostgrestException catch (e) {
      throw RepositoryException(
        e.code == '42P01'
            ? 'Falta la tabla de la ficha clinica (migracion 18).'
            : e.code == '42703'
                ? 'Falta la migracion 20 de la ficha (formato y secciones).'
                : 'No se pudo guardar la ficha (${e.code ?? 'sin codigo'}).',
        esRed: e.code == 'PGRST301' || e.message.contains('JWT'),
      );
    }
  }

  /// Alertas de un psicologo, con la paciente de cada una.
  ///
  /// `id_psicologo` puede venir nulo en la fila cuando el trigger no pudo
  /// resolverlo, asi que el filtro se hace en Dart y no solo en SQL: `or` con
  /// `is.null` no es equivalente a "me interesan las mias y las huerfanas".
  @override
  Future<List<Alerta>> alertas(
    int idPsicologo, {
    bool soloAbiertas = true,
  }) async {
    final cliente = await _cliente;
    // OJO: en supabase_flutter, `PostgrestFilterBuilder` extiende
    // `PostgrestTransformBuilder`, pero `.order()` devuelve el tipo base. Si el
    // `order` va en la inicializacion, la variable queda tipada como
    // TransformBuilder y un `.eq()` posterior deja de compilar. Por eso los
    // filtros se aplican primero y el orden al final.
    final base = cliente
        .from('alerta')
        .select(
          'id_alerta, id_paciente, id_psicologo, tipo_alerta, severidad, '
          'estado, motivo, fecha_alerta, '
          'paciente!alerta_id_paciente_fkey('
          'usuario!paciente_id_paciente_fkey(nombre))',
        )
        .eq('id_psicologo', idPsicologo);

    final consulta =
        soloAbiertas ? base.eq('estado', 'ABIERTA') : base;

    final datos = await _enviar(
      () => consulta.order('fecha_alerta', ascending: false).limit(200),
    );
    return aFilasPlanas(datos).map(Alerta.desdeFila).toList(growable: false);
  }

  @override
  Future<void> cambiarEstadoAlerta(int idAlerta, EstadoAlerta estado) async {
    final cliente = await _cliente;
    try {
      // `select` despues del update: si la RLS no deja tocar esa alerta,
      // PostgREST responde 200 con cero filas y sin error. Sin esto, la app
      // direia "atendida" y la alerta seguiria abierta.
      final filas = await cliente
          .from('alerta')
          .update({'estado': estado.valorBase})
          .eq('id_alerta', idAlerta)
          .select('id_alerta');
      if (filas.isEmpty) {
        throw const RepositoryException(
          'No se pudo actualizar la alerta.',
        );
      }
    } on AppConfigException catch (e) {
      throw RepositoryException(e.message, esRed: true);
    } on PostgrestException catch (e) {
      throw RepositoryException(
        'No se pudo actualizar la alerta (${e.code ?? 'sin codigo'}).',
        esRed: e.code == 'PGRST301' || e.message.contains('JWT'),
      );
    }
  }

  @override
  Future<List<MensajeChat>> mensajesChat(int idPsicologo, int idPaciente) async {
    final cliente = await _cliente;
    // Se piden los 200 mas recientes y se invierten: ordenar ascendente con
    // `limit` traia los 200 mas antiguos, y en un hilo largo el mensaje nuevo
    // no aparecia.
    final datos = await _enviar(() => cliente
        .from('mensaje_chat')
        .select('id_mensaje, autor_id, texto, fecha_envio')
        .eq('id_psicologo', idPsicologo)
        .eq('id_paciente', idPaciente)
        .order('fecha_envio', ascending: false)
        .limit(200));

    return datos.reversed.map(MensajeChat.desdeFila).toList(growable: false);
  }

  @override
  Future<void> enviarMensajeChat({
    required int idPsicologo,
    required int idPaciente,
    required String texto,
  }) async {
    final cliente = await _cliente;
    try {
      // `select` despues del insert: la RLS puede aceptar la peticion y no
      // insertar nada si el par no le pertenece a la cuenta.
      final filas = await cliente
          .from('mensaje_chat')
          .insert({
            'id_psicologo': idPsicologo,
            'id_paciente': idPaciente,
            'autor_id': idPsicologo,
            'texto': texto,
          })
          .select('id_mensaje');
      if (filas.isEmpty) {
        throw const RepositoryException(
          'No se pudo enviar el mensaje.',
        );
      }
    } on AppConfigException catch (e) {
      throw RepositoryException(e.message, esRed: true);
    } on PostgrestException catch (e) {
      throw RepositoryException(
        'No se pudo enviar el mensaje (${e.code ?? 'sin codigo'}).',
        esRed: e.code == 'PGRST301' || e.message.contains('JWT'),
      );
    }
  }

  @override
  Future<void Function()> escucharChat(
    int idPsicologo,
    int idPaciente,
    void Function() alCambiar,
  ) async {
    final cliente = await _cliente;
    final canal = cliente.channel('chat-$idPsicologo-$idPaciente');

    canal
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'mensaje_chat',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id_paciente',
            value: idPaciente,
          ),
          callback: (_) => alCambiar(),
        )
        .subscribe();

    return canal.unsubscribe;
  }

  /// Registros de animo de los pacientes del psicologo, de los ultimos
  /// [dias] dias.
  ///
  /// No se filtra por paciente a proposito: la politica `seguimiento_select`
  /// ya deja ver solo los registros de quien tiene cita con el psicologo, y
  /// un filtro en la consulta solo anadiria un segundo sitio donde la regla
  /// se pueda equivocar.
  @override
  Future<List<SeguimientoDiario>> seguimientoDePacientes({int dias = 7}) async {
    final cliente = await _cliente;
    final desde = _soloFecha(
      DateTime.now().subtract(Duration(days: dias - 1)),
    );

    final datos = await _enviar(() => cliente
        .from('seguimiento_diario')
        .select(
          'id_registro, id_paciente, fecha, nivel_animo, es_critico, comentarios',
        )
        .gte('fecha', desde)
        .order('fecha', ascending: true));

    return datos.map(SeguimientoDiario.desdeFila).toList(growable: false);
  }

  @override
  Future<List<TareaRecomendada>> tareas(int idPsicologo) async {
    final cliente = await _cliente;
    final datos = await _enviar(() => cliente
        .from('tarea_recomendada')
        .select(
          'id_paciente, id_psicologo, descripcion, fecha_asignacion, completada',
        )
        .eq('id_psicologo', idPsicologo)
        .order('fecha_asignacion', ascending: false));

    return datos.map(TareaRecomendada.desdeFila).toList(growable: false);
  }


  /// Historico de animo de un paciente para la grafica.
  ///
  /// [dias] limita la ventana hacia atras desde hoy.
  Future<List<SeguimientoDiario>> seguimiento(
    int idPaciente, {
    int dias = 7,
  }) async {
    final cliente = await _cliente;
    final desde = DateTime.now().subtract(Duration(days: dias));

    final datos = await _enviar(() => cliente
        .from('seguimiento_diario')
        .select('id_registro, id_paciente, fecha, nivel_animo, es_critico, comentarios')
        .eq('id_paciente', idPaciente)
        .gte('fecha', _soloFecha(desde))
        .order('fecha', ascending: true));

    return datos.map(SeguimientoDiario.desdeFila).toList(growable: false);
  }

  /// Convierte a `YYYY-MM-DD` porque `seguimiento_diario.fecha` es `date`, no
  /// `timestamptz`. Mandar un ISO completo con zona lo hace fallar.
  static String _soloFecha(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Franjas disponibles del psicologo en los proximos [dias] dias.
  ///
  /// Se devuelven en UTC tal como las entrega la base. La pantalla las pasa
  /// a hora de Colombia para saber que dias estan activos.
  @override
  Future<List<({DateTime inicio, DateTime fin})>> disponibilidadFutura(
    int idPsicologo, {
    int dias = 28,
  }) async {
    final cliente = await _cliente;
    final ahora = DateTime.now().toUtc();
    final hasta = ahora.add(Duration(days: dias));

    final filas = await _enviar(() => cliente
        .from('disponibilidad')
        .select('fecha_hora_inicio, fecha_hora_fin')
        .eq('id_psicologo', idPsicologo)
        .eq('estado', 'DISPONIBLE')
        .gte('fecha_hora_inicio', ahora.toIso8601String())
        .lt('fecha_hora_inicio', hasta.toIso8601String())
        .order('fecha_hora_inicio', ascending: true));

    return [
      for (final fila in filas)
        (
          inicio: DateTime.parse(fila['fecha_hora_inicio'] as String),
          fin: DateTime.parse(fila['fecha_hora_fin'] as String),
        ),
    ];
  }

  /// Reemplaza la agenda futura del psicologo.
  ///
  /// No toca las franjas que ya tienen una cita activa: ni las borra ni las
  /// duplica. Las demas franjas libres futuras se borran y se insertan las
  /// que genera la pantalla.
  @override
  Future<void> guardarDisponibilidad(
    int idPsicologo,
    List<({DateTime inicio, DateTime fin})> slots,
  ) async {
    final cliente = await _cliente;
    try {
      final ahora = DateTime.now().toUtc();

      final citas = await cliente
          .from('cita')
          .select('fecha_hora')
          .eq('id_psicologo', idPsicologo)
          .gte('fecha_hora', ahora.toIso8601String())
          .inFilter('estado_cita', const ['PENDIENTE', 'CONFIRMADA']);
      final reservados = {
        for (final fila in citas)
          DateTime.parse(fila['fecha_hora'] as String).toUtc(),
      };

      final libres = await cliente
          .from('disponibilidad')
          .select('id_disponibilidad, fecha_hora_inicio')
          .eq('id_psicologo', idPsicologo)
          .eq('estado', 'DISPONIBLE')
          .gte('fecha_hora_inicio', ahora.toIso8601String());
      final idsBorrar = [
        for (final fila in libres)
          if (!reservados.contains(
            DateTime.parse(fila['fecha_hora_inicio'] as String).toUtc(),
          ))
            fila['id_disponibilidad'] as int,
      ];

      // shortcut: borrar e insertar no es atomico; si falla el insert quedan
      // franjas libres borradas. Con volumen bajo se acepta; mover a un RPC
      // transaccional cuando la agenda se comparta.
      if (idsBorrar.isNotEmpty) {
        await cliente
            .from('disponibilidad')
            .delete()
            .inFilter('id_disponibilidad', idsBorrar);
      }

      final nuevas = [
        for (final slot in slots)
          if (!reservados.contains(slot.inicio.toUtc()))
            {
              'id_psicologo': idPsicologo,
              'fecha_hora_inicio': slot.inicio.toIso8601String(),
              'fecha_hora_fin': slot.fin.toIso8601String(),
              'estado': 'DISPONIBLE',
            },
      ];
      if (nuevas.isNotEmpty) {
        await cliente.from('disponibilidad').insert(nuevas);
      }
    } on AppConfigException catch (e) {
      throw RepositoryException(e.message, esRed: true);
    } on PostgrestException catch (e) {
      throw RepositoryException(
        'No se pudo guardar la agenda (${e.code ?? 'sin codigo'}).',
        esRed: e.code == 'PGRST301' || e.message.contains('JWT'),
      );
    }
  }

  /// Guarda la tarifa base del psicologo.
  ///
  /// `psicologo` solo tiene una columna numerica, sin moneda ni tipo de
  /// tarifa. La pantalla la interpreta como COP.
  @override
  Future<void> actualizarTarifaBase(int idPsicologo, num tarifa) async {
    final cliente = await _cliente;
    try {
      final filas = await cliente
          .from('psicologo')
          .update({'tarifa_base': tarifa})
          .eq('id_psicologo', idPsicologo)
          .select('id_psicologo');
      if (filas.isEmpty) {
        throw const RepositoryException('No se pudo actualizar la tarifa.');
      }
    } on AppConfigException catch (e) {
      throw RepositoryException(e.message, esRed: true);
    } on PostgrestException catch (e) {
      throw RepositoryException(
        'No se pudo actualizar la tarifa (${e.code ?? 'sin codigo'}).',
        esRed: e.code == 'PGRST301' || e.message.contains('JWT'),
      );
    }
  }

  /// Crea la tarea con la que el paciente completa el instrumento.
  @override
  Future<void> asignarTestComoTarea({
    required int idPsicologo,
    required int idPaciente,
    required String instrumento,
  }) async {
    final cliente = await _cliente;
    try {
      await cliente.from('tarea_recomendada').insert(<String, dynamic>{
        'id_paciente': idPaciente,
        'id_psicologo': idPsicologo,
        'descripcion': 'Completar test $instrumento',
        'fecha_asignacion': DateTime.now().toUtc().toIso8601String(),
        'completada': false,
      });
    } on AppConfigException catch (e) {
      throw RepositoryException(e.message, esRed: true);
    } on PostgrestException catch (e) {
      throw RepositoryException(
        e.code == '42501'
            ? 'La base no permite asignar tareas todavia (falta la '
                'migracion 22).'
            : 'No se pudo asignar el test (${e.code ?? 'sin codigo'}).',
        esRed: e.code == 'PGRST301' || e.message.contains('JWT'),
      );
    }
  }

  /// Guarda el resultado de un test en `evaluacion_paciente`.
  ///
  /// Una cita puede repetir el instrumento, asi que primero se busca la fila;
  /// si existe se actualiza y si no se inserta. No se usa `upsert` porque
  /// `id_cita` no esta declarado unico en la base real.
  @override
  Future<void> guardarEvaluacionTest(EvaluacionTest evaluacion) async {
    final cliente = await _cliente;
    try {
      final tests = await cliente
          .from('test_psicometrico')
          .select('id_test')
          .eq('codigo', evaluacion.instrumento)
          .maybeSingle();
      if (tests == null) {
        throw RepositoryException(
          'El instrumento ${evaluacion.instrumento} no esta en el catalogo '
          '(migracion 21).',
        );
      }

      final valores = <String, dynamic>{
        'id_cita': evaluacion.idCita,
        'id_paciente': evaluacion.idPaciente,
        'id_test': tests['id_test'],
        'puntaje_total': evaluacion.puntaje,
        'respuestas': evaluacion.respuestas,
        'completado': true,
        'fecha_completado': DateTime.now().toUtc().toIso8601String(),
      };

      final existente = await cliente
          .from('evaluacion_paciente')
          .select('id_evaluacion')
          .eq('id_cita', evaluacion.idCita)
          .eq('id_test', tests['id_test'])
          .maybeSingle();

      if (existente == null) {
        await cliente.from('evaluacion_paciente').insert(valores);
      } else {
        await cliente
            .from('evaluacion_paciente')
            .update(valores)
            .eq('id_evaluacion', existente['id_evaluacion']);
      }
    } on AppConfigException catch (e) {
      throw RepositoryException(e.message, esRed: true);
    } on PostgrestException catch (e) {
      throw RepositoryException(
        e.code == '42P01'
            ? 'Falta la tabla de evaluaciones (migracion 21).'
            : e.code == '42703'
                ? 'Falta la migracion 21 (respuestas del test).'
                : 'No se pudo guardar el resultado (${e.code ?? 'sin codigo'}).',
        esRed: e.code == 'PGRST301' || e.message.contains('JWT'),
      );
    }
  }

  /// Llama a la Edge Function `analisis-test`.
  ///
  /// La funcion guarda la sugerencia en `analisis_test_ia`; aqui solo se
  /// devuelve lo que respondio para pintarlo sin releer la tabla.
  @override
  Future<AnalisisIa> analizarTestConIa({
    required EvaluacionTest evaluacion,
    required int idPsicologo,
    required int maximo,
    String? nota,
  }) async {
    final cliente = await _cliente;
    try {
      final respuesta = await cliente.functions.invoke(
        'analisis-test',
        body: <String, dynamic>{
          'idCita': evaluacion.idCita,
          'idPsicologo': idPsicologo,
          'instrumento': evaluacion.instrumento,
          'puntaje': evaluacion.puntaje,
          'maximo': maximo,
          'respuestas': evaluacion.respuestas,
          if (nota != null && nota.trim().isNotEmpty) 'nota': nota,
        },
      );
      final datos = respuesta.data;
      if (datos is! Map<String, dynamic>) {
        throw const RepositoryException(
          'La IA devolvio una respuesta que no se pudo leer.',
        );
      }
      if (datos['error'] != null) {
        throw RepositoryException('${datos['error']}');
      }
      return AnalisisIa(
        instrumento: evaluacion.instrumento,
        puntaje: evaluacion.puntaje,
        resumen: '${datos['resumen'] ?? ''}',
        sugerencias: datos['sugerencias'] is List
            ? (datos['sugerencias'] as List)
                .map((valor) => valor.toString())
                .toList()
            : const <String>[],
        prioridad: '${datos['prioridad'] ?? 'media'}',
      );
    } on FunctionException catch (e) {
      final detalle = e.details;
      final mensaje = detalle is Map && detalle['error'] != null
          ? '${detalle['error']}'
          : 'La IA no esta disponible (${e.status}). Si la funcion '
              '`analisis-test` no esta desplegada, el estado sera 404.';
      throw RepositoryException(mensaje, esRed: e.status >= 500);
    } on AppConfigException catch (e) {
      throw RepositoryException(e.message, esRed: true);
    }
  }

  /// Sugerencias ya guardadas de una cita.
  @override
  Future<List<AnalisisIa>> analisisDeCita(int idCita) async {
    final cliente = await _cliente;
    final filas = await _enviar(() async {
      final respuesta = await cliente
          .from('analisis_test_ia')
          .select('instrumento, puntaje, sugerencia, creado_en')
          .eq('id_cita', idCita)
          .order('creado_en', ascending: false);
      return respuesta.cast<Map<String, dynamic>>();
    });
    return filas.map(AnalisisIa.desdeFila).toList();
  }

  /// Traduce el error de PostgREST a algo mostrable.
  Future<List<Map<String, dynamic>>> _enviar(    Future<List<Map<String, dynamic>>> Function() accion,
  ) async {
    try {
      return await accion();
    } on AppConfigException catch (e) {
      throw RepositoryException(e.message, esRed: true);
    } on PostgrestException catch (e) {
      throw RepositoryException(
        'No se pudieron leer los datos (${e.code ?? 'sin codigo'}).',
        esRed: e.code == 'PGRST301' || e.message.contains('JWT'),
      );
    } catch (e) {
      // El detalle va al log de depuracion, no a la pantalla: el mensaje
      // crudo puede traer fragmentos de SQL y nombres de columna, y eso no
      // se le muestra a quien esta usando la app.
      if (kDebugMode) {
        debugPrint('[Mindjora] Fallo inesperado al leer los datos: $e');
      }
      throw const RepositoryException(
        'No se pudieron leer los datos. Intenta de nuevo.',
      );
    }
  }
}