import 'package:mindjora_clinica/models/alerta.dart';
import 'package:mindjora_clinica/models/analisis_ia.dart';
import 'package:mindjora_clinica/models/cita.dart';
import 'package:mindjora_clinica/models/ficha_clinica.dart';
import 'package:mindjora_clinica/models/mensaje_chat.dart';
import 'package:mindjora_clinica/models/perfil_psicologo.dart';
import 'package:mindjora_clinica/models/tarea.dart';
import 'package:mindjora_clinica/repositories/psicologo_data_source.dart';

/// Fuente de datos falsa para los tests de la pantalla del psicologo.
///
/// Devuelve los mismos nombres que la app mostraba antes de conectada a la
/// base. Asi los tests que verifican textos siguen siendo validos y ademas se
/// comprueba que la pantalla arma la vista con datos externos.
///
/// Registra en [llamadas] que se le pidio la agenda, para poder afirmar que la
/// pantalla realmente consulto y no uso datos sueltos.
class FakePsicologoData implements PsicologoDataSource {
  FakePsicologoData({
    List<Cita>? citas,
    List<Alerta>? alertas_,
    PerfilPsicologo? perfil,
    List<SeguimientoDiario>? seguimiento,
    List<TareaRecomendada>? tareas,
    this.idPsicologoRespuesta = 19,
    this.fallaAlCargar = false,
    this.fallaSoloElPerfil = false,
    this.errorAlGuardar,
    this.duracionCarga = Duration.zero,
  })  : citas = citas ?? _citasPorDefecto(),
        alertasDe = alertas_ ?? _alertasPorDefecto(),
        perfil_ = perfil ?? _perfilPorDefecto(),
        seguimientoDe = seguimiento ?? _seguimientoPorDefecto(),
        tareasDe = tareas ?? _tareasPorDefecto();

  static const int idPsicologoDemo = 19;

  List<Cita> citas;
  List<Alerta> alertasDe;

  /// Registros diarios de animo que devuelve [seguimientoDePacientes].
  List<SeguimientoDiario> seguimientoDe;

  /// Tareas terapeuticas que devuelve [tareas].
  List<TareaRecomendada> tareasDe;

  /// Franjas que devuelve [disponibilidadFutura] y ultima agenda guardada.
  List<({DateTime inicio, DateTime fin})> disponibilidad = const [];

  /// Ultima tarifa que recibio [actualizarTarifaBase].
  num? tarifaGuardada;

  /// Perfil que devuelve [perfil]. Se puede pasar otro para comprobar que el
  /// encabezado usa datos externos y no el nombre que esta escrito en el
  /// widget.
  PerfilPsicologo perfil_;

  final int idPsicologoRespuesta;

  /// Si es `true`, solo el perfil falla. La agenda y las alertas deben seguir
  /// llego: el encabezado no puede dejar en blanco el resto de la pantalla.
  final bool fallaSoloElPerfil;

  /// Si es `true`, toda consulta lanza. Sirve para probar el estado de error.
  final bool fallaAlCargar;

  /// Mensaje que lanza [actualizarNombre]. Sirve para probar el error de
  /// guardado (por ejemplo, una cuenta sin permiso sobre su fila).
  final String? errorAlGuardar;

  /// Ultimo nombre que recibio [actualizarNombre]. El test comprueba que lo
  /// que se guardo es lo que se escribio en el formulario.
  String? nombreGuardado;

  /// Ultima foto que recibio [actualizarAvatar].
  ({int largo, String extension, String url})? avatarSubido;

  /// Retardo artificial antes de responder.
  ///
  /// Sin esto el estado de carga es imposible de observar: una corrutina sin
  /// esperas reales resuelve en el microtask siguiente y la pantalla ya esta
  /// poblada cuando el test hace su primer `pump`.
  final Duration duracionCarga;

  /// Registro de llamadas, para verificar que la UI consulta de verdad.
  final List<String> llamadas = <String>[];

  @override
  Future<int> idPsicologo() async {
    llamadas.add('idPsicologo');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    if (fallaAlCargar) throw Exception('sin red');
    return idPsicologoRespuesta;
  }

  @override
  Future<PerfilPsicologo> perfil(int idPsicologo) async {
    llamadas.add('perfil($idPsicologo)');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    if (fallaAlCargar || fallaSoloElPerfil) throw Exception('sin red');
    return perfil_;
  }

  @override
  Future<List<Cita>> agenda(
    int idPsicologo, {
    DateTime? desde,
    DateTime? hasta,
    bool soloPendientes = false,
  }) async {
    llamadas.add('agenda($idPsicologo)');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    if (fallaAlCargar) throw Exception('sin red');
    if (soloPendientes) return citas.where((c) => c.estado.ocupaSlot).toList();
    return List<Cita>.of(citas);
  }

  @override
  Future<List<Alerta>> alertas(int idPsicologo, {bool soloAbiertas = true}) async {
    llamadas.add('alertas($idPsicologo)');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    if (fallaAlCargar) throw Exception('sin red');
    if (soloAbiertas) return alertasDe.where((a) => a.abierta).toList();
    return List<Alerta>.of(alertasDe);
  }

  @override
  Future<void> cambiarEstadoAlerta(int idAlerta, EstadoAlerta estado) async {
    llamadas.add('cambiarEstadoAlerta($idAlerta, ${estado.valorBase})');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    if (fallaAlCargar) throw Exception('sin red');
    // Se aplica de verdad: si no, la pantalla recargaria y la alerta seguiria
    // abierta, y el test no notaria la diferencia.
    final indice = alertasDe.indexWhere((a) => a.id == idAlerta);
    if (indice < 0) throw Exception('no existe la alerta $idAlerta');
    final alerta = alertasDe[indice];
    alertasDe[indice] = Alerta(
      id: alerta.id,
      idPaciente: alerta.idPaciente,
      idPsicologo: alerta.idPsicologo,
      tipo: alerta.tipo,
      severidad: alerta.severidad,
      estado: estado,
      motivo: alerta.motivo,
      fechaAlerta: alerta.fechaAlerta,
      nombrePaciente: alerta.nombrePaciente,
    );
  }

  /// Ficha por cita. Vacia si la cita no tiene nota todavia.
  final Map<int, FichaClinica> fichas = <int, FichaClinica>{};

  /// Mensajes del chat por paciente. La clave es `id_paciente`.
  final Map<int, List<MensajeChat>> mensajesChatDe = <int, List<MensajeChat>>{};

  @override
  Future<List<MensajeChat>> mensajesChat(int idPsicologo, int idPaciente) async {
    llamadas.add('mensajesChat($idPsicologo, $idPaciente)');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    if (fallaAlCargar) throw Exception('sin red');
    return List<MensajeChat>.of(mensajesChatDe[idPaciente] ?? const []);
  }

  @override
  Future<void> enviarMensajeChat({
    required int idPsicologo,
    required int idPaciente,
    required String texto,
  }) async {
    llamadas.add('enviarMensajeChat($idPsicologo, $idPaciente)');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    final error = errorAlGuardar;
    if (error != null) throw RepositoryException(error);
    final lista = mensajesChatDe.putIfAbsent(idPaciente, () => <MensajeChat>[]);
    lista.add(MensajeChat(
      id: lista.length + 1,
      autorId: idPsicologo,
      texto: texto,
      fecha: DateTime.now(),
    ));
  }

  @override
  Future<void Function()> escucharChat(
    int idPsicologo,
    int idPaciente,
    void Function() alCambiar,
  ) async {
    llamadas.add('escucharChat($idPsicologo, $idPaciente)');
    return () {};
  }

  @override
  Future<FichaClinica?> fichaDeCita(int idCita) async {
    llamadas.add('fichaDeCita($idCita)');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    if (fallaAlCargar) throw Exception('sin red');
    return fichas[idCita];
  }

  @override
  Future<void> guardarFicha(FichaClinica ficha) async {
    llamadas.add('guardarFicha(${ficha.idCita})');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    final error = errorAlGuardar;
    if (error != null) throw RepositoryException(error);
    fichas[ficha.idCita] = ficha;
  }

  @override
  Future<void> cambiarEstadoCita(int idCita, EstadoCita estado) async {
    llamadas.add('cambiarEstadoCita($idCita, ${estado.valorBase})');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    final error = errorAlGuardar;
    if (error != null) throw RepositoryException(error);
    final indice = citas.indexWhere((c) => c.id == idCita);
    if (indice < 0) throw Exception('no existe la cita $idCita');
    final cita = citas[indice];
    citas[indice] = Cita(
      id: cita.id,
      idPaciente: cita.idPaciente,
      idPsicologo: cita.idPsicologo,
      fechaHora: cita.fechaHora,
      estado: estado,
      modalidad: cita.modalidad,
      motivoConsulta: cita.motivoConsulta,
      nombrePaciente: cita.nombrePaciente,
    );
  }

  @override
  Future<void> actualizarNombre(int idPsicologo, String nombre) async {
    llamadas.add('actualizarNombre($idPsicologo)');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    final error = errorAlGuardar;
    if (error != null) throw RepositoryException(error);
    nombreGuardado = nombre;
    // Se aplica de verdad: la pantalla descarta los cambios contra el perfil
    // cargado, y si el fake no cambia, el test no lo nota.
    perfil_ = perfil_.copyWith(nombre: nombre);
  }

  @override
  Future<String> actualizarAvatar(
    int idPsicologo, {
    required List<int> bytes,
    required String extension,
  }) async {
    llamadas.add('actualizarAvatar($idPsicologo)');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    final error = errorAlGuardar;
    if (error != null) throw RepositoryException(error);
    final url = 'https://cdn.test/avatares/avatar-nuevo.$extension';
    avatarSubido = (largo: bytes.length, extension: extension, url: url);
    perfil_ = perfil_.copyWith(fotoUrl: url);
    return url;
  }

  @override
  Future<List<SeguimientoDiario>> seguimientoDePacientes({int dias = 7}) async {
    llamadas.add('seguimientoDePacientes($dias)');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    if (fallaAlCargar) throw Exception('sin red');
    return List<SeguimientoDiario>.of(seguimientoDe);
  }

  @override
  Future<List<TareaRecomendada>> tareas(int idPsicologo) async {
    llamadas.add('tareas($idPsicologo)');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    if (fallaAlCargar) throw Exception('sin red');
    return List<TareaRecomendada>.of(tareasDe);
  }

  @override
  Future<List<({DateTime inicio, DateTime fin})>> disponibilidadFutura(
    int idPsicologo, {
    int dias = 28,
  }) async {
    llamadas.add('disponibilidadFutura($idPsicologo)');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    if (fallaAlCargar) throw Exception('sin red');
    return List<({DateTime inicio, DateTime fin})>.of(disponibilidad);
  }

  @override
  Future<void> guardarDisponibilidad(
    int idPsicologo,
    List<({DateTime inicio, DateTime fin})> slots,
  ) async {
    llamadas.add('guardarDisponibilidad(${slots.length})');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    final error = errorAlGuardar;
    if (error != null) throw RepositoryException(error);
    disponibilidad = List<({DateTime inicio, DateTime fin})>.of(slots);
  }

  @override
  Future<void> actualizarTarifaBase(int idPsicologo, num tarifa) async {
    llamadas.add('actualizarTarifaBase($idPsicologo)');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    final error = errorAlGuardar;
    if (error != null) throw RepositoryException(error);
    tarifaGuardada = tarifa;
  }

  /// Ultima evaluacion recibida por [guardarEvaluacionTest].
  EvaluacionTest? evaluacionGuardada;

  /// Ultimo test asignado por [asignarTestComoTarea].
  ({int idPsicologo, int idPaciente, String instrumento})? tareaAsignada;

  @override
  Future<void> asignarTestComoTarea({
    required int idPsicologo,
    required int idPaciente,
    required String instrumento,
  }) async {
    llamadas.add('asignarTestComoTarea($instrumento)');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    final error = errorAlGuardar;
    if (error != null) throw RepositoryException(error);
    tareaAsignada = (
      idPsicologo: idPsicologo,
      idPaciente: idPaciente,
      instrumento: instrumento,
    );
  }

  /// Analisis que devuelve [analizarTestConIa].
  AnalisisIa analisisRespuesta = const AnalisisIa(
    instrumento: 'PHQ-9',
    puntaje: 12,
    resumen: 'Resumen de prueba.',
    sugerencias: <String>['Sugerencia de prueba.'],
    prioridad: 'media',
  );

  List<AnalisisIa> analisisGuardados = const <AnalisisIa>[];

  @override
  Future<void> guardarEvaluacionTest(EvaluacionTest evaluacion) async {
    llamadas.add('guardarEvaluacionTest(${evaluacion.instrumento})');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    final error = errorAlGuardar;
    if (error != null) throw RepositoryException(error);
    evaluacionGuardada = evaluacion;
  }

  @override
  Future<AnalisisIa> analizarTestConIa({
    required EvaluacionTest evaluacion,
    required int idPsicologo,
    required int maximo,
    String? nota,
  }) async {
    llamadas.add('analizarTestConIa(${evaluacion.instrumento})');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    final error = errorAlGuardar;
    if (error != null) throw RepositoryException(error);
    return analisisRespuesta;
  }

  @override
  Future<List<AnalisisIa>> analisisDeCita(int idCita) async {
    llamadas.add('analisisDeCita($idCita)');
    if (duracionCarga > Duration.zero) await Future<void>.delayed(duracionCarga);
    return analisisGuardados;
  }

  /// Mismo reparto que la base sembrada: cuatro citas y la inmediata es una
  /// teleconsulta de Jaider.
  ///
  /// Las horas se calculan todas relativas a `ahora`, en orden. Antes la cita
  /// presencial estaba a las 19:00 en punto y la teleconsulta 30 minutos en
  /// el futuro, asi que dependia de la hora del reloj: si eran las 18:50, la
  /// presencial ganaba y la pantalla no mostraba la sala virtual. Los tests
  /// fallaban por el reloj, no por el codigo.
  static List<Cita> _citasPorDefecto() {
    final ahora = DateTime.now();

    return <Cita>[
      // Inmediata: 30 min, teleconsulta. Tiene que ser la mas proxima.
      Cita(
        id: 1,
        idPaciente: 21,
        idPsicologo: idPsicologoDemo,
        fechaHora: ahora.add(const Duration(minutes: 30)),
        estado: EstadoCita.confirmada,
        modalidad: TipoModalidad.teleconsulta,
        motivoConsulta: 'Primera Sesion Evaluacion',
        nombrePaciente: 'Jaider Mercado',
      ),
      Cita(
        id: 2,
        idPaciente: 22,
        idPsicologo: idPsicologoDemo,
        fechaHora: ahora.add(const Duration(hours: 2)),
        estado: EstadoCita.confirmada,
        modalidad: TipoModalidad.presencial,
        motivoConsulta: 'Seguimiento Ansiedad Social',
        nombrePaciente: 'Oscar Flerez',
      ),
      Cita(
        id: 3,
        idPaciente: 20,
        idPsicologo: idPsicologoDemo,
        fechaHora: ahora.add(const Duration(days: 1)),
        estado: EstadoCita.pendiente,
        modalidad: TipoModalidad.teleconsulta,
        motivoConsulta: 'Terapia Individual TCC',
        nombrePaciente: 'Karen Lucia Zapata Castaño',
      ),
      Cita(
        id: 4,
        idPaciente: 20,
        idPsicologo: idPsicologoDemo,
        fechaHora: ahora.subtract(const Duration(hours: 2)),
        estado: EstadoCita.completada,
        modalidad: TipoModalidad.presencial,
        motivoConsulta: 'Terapia Individual TCC',
        nombrePaciente: 'Karen Lucia Zapata Castaño',
      ),
    ];
  }

  /// Registro diario de animo de los tres pacientes de la siembra.
  ///
  /// Karen (id 20) registro 5 de los ultimos 7 dias, Jaider (21) 2, Oscar
  /// (22) los 7. Con eso se pueden comprobar los tres casos de la adherencia:
  /// alta, media y completa.
  static List<SeguimientoDiario> _seguimientoPorDefecto() {
    final hoy = DateTime.now();
    DateTime hace(int dias) => DateTime(
          hoy.year,
          hoy.month,
          hoy.day,
        ).subtract(Duration(days: dias));

    final registros = <SeguimientoDiario>[];
    void agregar(int idPaciente, int diasAtras, int nivel) {
      registros.add(SeguimientoDiario(
        id: registros.length + 1,
        idPaciente: idPaciente,
        fecha: hace(diasAtras),
        nivelAnimo: nivel,
        comentarios: 'Registro de prueba',
      ));
    }

    // Karen: 5 dias de 7.
    agregar(20, 0, 64);
    agregar(20, 1, 65);
    agregar(20, 2, 70);
    agregar(20, 4, 66);
    agregar(20, 6, 70);
    // Jaider: 2 dias de 7, y hoy no registro (2 dias sin registro).
    agregar(21, 1, 18);
    agregar(21, 2, 15);
    // Oscar: 7 de 7.
    for (var dias = 0; dias < 7; dias++) {
      agregar(22, dias, 72);
    }
    return registros;
  }

  /// Tareas: Karen tiene una pendiente, Jaider otra, Oscar ninguna.
  static List<TareaRecomendada> _tareasPorDefecto() {
    final ahora = DateTime.now();
    return <TareaRecomendada>[
      TareaRecomendada(
        idPaciente: 20,
        idPsicologo: idPsicologoDemo,
        descripcion: 'Registro de animo de la sesion',
        fechaAsignacion: ahora.subtract(const Duration(days: 1)),
        completada: false,
      ),
      TareaRecomendada(
        idPaciente: 21,
        idPsicologo: idPsicologoDemo,
        descripcion: 'Completar ficha de admision',
        fechaAsignacion: ahora.subtract(const Duration(days: 2)),
        completada: false,
      ),
    ];
  }

  /// Perfil de la psicologa del repo sembrado.
  ///
  /// `es_independiente` en `true` y `tarifa_base` en 180000 son los valores
  /// reales de la fila 19. Las credenciales simulan una solicitud APROBADA:
  /// en la base viven en `solicitud_psicologo`, no en `psicologo`.
  static PerfilPsicologo _perfilPorDefecto() => const PerfilPsicologo(
        id: idPsicologoDemo,
        nombre: 'Yani Casiani',
        esIndependiente: true,
        tarifaBase: 180000,
        email: 'yani.casiani@mindjora.demo',
        estadoSolicitud: 'APROBADA',
        tituloProfesional: 'Psicóloga clínica',
        numeroColegiatura: '8421',
        telefono: '+57 300 123 4567',
        enfoques: <String>[
          'TCC (Cognitivo-Conductual)',
          'Mindfulness & ACT',
        ],
      );

  /// Las dos alertas que genero el trigger con los datos sembrados: la de
  /// Karen es MEDIA y la de Jaider es ALTA. Como el tablero ordena por
  /// gravedad, la que sale destacada es la de Jaider.
  static List<Alerta> _alertasPorDefecto() => <Alerta>[
        Alerta(
          id: 1,
          idPaciente: 20,
          idPsicologo: idPsicologoDemo,
          tipo: TipoAlerta.caidaSostenida,
          severidad: Severidad.media,
          estado: EstadoAlerta.abierta,
          motivo: 'Caida del 48% frente a la media de 7 dias (68 -> 35).',
          fechaAlerta: DateTime.now().subtract(const Duration(hours: 5)),
          nombrePaciente: 'Karen Lucia Zapata Castaño',
        ),
        Alerta(
          id: 2,
          idPaciente: 21,
          idPsicologo: idPsicologoDemo,
          tipo: TipoAlerta.animoBajoConsecutivo,
          severidad: Severidad.alta,
          estado: EstadoAlerta.abierta,
          motivo: 'Animo bajo en 3 dias consecutivos (ultimo registro: 12 de 100).',
          fechaAlerta: DateTime.now().subtract(const Duration(hours: 2)),
          nombrePaciente: 'Jaider Mercado',
        ),
      ];
}
