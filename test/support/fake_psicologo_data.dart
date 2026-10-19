import 'package:mindjora_clinica/models/alerta.dart';
import 'package:mindjora_clinica/models/cita.dart';
import 'package:mindjora_clinica/models/perfil_psicologo.dart';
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
    this.idPsicologoRespuesta = 19,
    this.fallaAlCargar = false,
    this.fallaSoloElPerfil = false,
    this.duracionCarga = Duration.zero,
  })  : citas = citas ?? _citasPorDefecto(),
        alertasDe = alertas_ ?? _alertasPorDefecto(),
        perfil_ = perfil ?? _perfilPorDefecto();

  static const int idPsicologoDemo = 19;

  List<Cita> citas;
  List<Alerta> alertasDe;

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

  /// Perfil de la psicologa del repo sembrado.
  ///
  /// `es_independiente` en `true` y `tarifa_base` en 180000 son los valores
  /// reales de la fila 19.
  static PerfilPsicologo _perfilPorDefecto() => const PerfilPsicologo(
        id: idPsicologoDemo,
        nombre: 'Yani Casiani',
        esIndependiente: true,
        tarifaBase: 180000,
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
