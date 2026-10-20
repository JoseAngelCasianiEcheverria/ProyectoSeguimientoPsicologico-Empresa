import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_config.dart';
import '../core/join_reader.dart';
import '../core/supabase_client.dart';
import '../models/alerta.dart';
import '../models/cita.dart';
import '../models/perfil_psicologo.dart';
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
            'usuario!psicologo_id_psicologo_fkey(nombre)',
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
    return PerfilPsicologo.desdeFila(aFilasPlanas([datos])[0]);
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

  /// Alertas ordenadas por gravedad: primero las criticas.
  ///
  /// La consulta ordena por fecha; el tablero necesita orden por severidad. Es
  /// una reordenacion en memoria a proposito: `severidad` es un enum de la
  /// base, y ordenar por el texto daria 'ALTA' antes que 'CRITICA'.
  Future<List<Alerta>> alertasPorGravedad(int idPsicologo) async {
    final lista = await alertas(idPsicologo);
    lista.sort((a, b) {
      final porSeveridad = b.severidad.indice.compareTo(a.severidad.indice);
      if (porSeveridad != 0) return porSeveridad;
      return b.fechaAlerta.compareTo(a.fechaAlerta);
    });
    return lista;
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

  /// Traduce el error de PostgREST a algo mostrable.
  Future<List<Map<String, dynamic>>> _enviar(
    Future<List<Map<String, dynamic>>> Function() accion,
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