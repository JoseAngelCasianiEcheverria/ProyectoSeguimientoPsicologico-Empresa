import 'package:flutter/foundation.dart';

import '../models/alerta.dart';
import '../models/analisis_ia.dart';
import '../models/cita.dart';
import '../models/ficha_clinica.dart';
import '../models/mensaje_chat.dart';
import '../models/perfil_psicologo.dart';
import '../models/tarea.dart';
import 'psicologo_repository.dart';

/// Error de la capa de datos, ya traducido a algo mostrable.
///
/// Sin esto, un `PostgrestException` crudo sube hasta la pantalla y el usuario
/// ve un mensaje tecnico.
class RepositoryException implements Exception {
  const RepositoryException(this.message, {this.esRed = false});

  final String message;

  /// `true` si el problema parece de conectividad o de sesion, no de la
  /// consulta. La UI puede ofrecer "reintentar" en ese caso.
  final bool esRed;

  @override
  String toString() => message;
}

/// Lo que la pantalla del psicologo necesita de la capa de datos.
///
/// Existe como interfaz y no se consume `PsicologoRepository` directo por dos
/// razones:
///
/// 1. Los tests no pueden pegarle a la red. Con una interfaz pueden inyectar
///    un doble y comprobar la pantalla sin Supabase.
/// 2. Permite cambiar de implementacion sin tocar la UI, por ejemplo un cache
///    local mas adelante.
abstract interface class PsicologoDataSource {
  /// Identificador del psicologo whose panel se esta mostrando.
  Future<int> idPsicologo();

  /// Nombre y datos del psicologo, para el encabezado.
  ///
  /// Se consulta porque el encabezado antes lo traia escrito en el widget.
  Future<PerfilPsicologo> perfil(int idPsicologo);

  /// Guarda el nombre del psicologo.
  ///
  /// Es lo unico de la ficha que la cuenta puede editar: `usuario.nombre`. Las
  /// credenciales profesionales viven en `solicitud_psicologo`, que solo
  /// actualiza administracion (`solicitud_update`), y el correo es de Auth.
  ///
  /// Lanza [RepositoryException] si la RLS deja el UPDATE en cero filas.
  Future<void> actualizarNombre(int idPsicologo, String nombre);

  /// Sube una foto nueva, la deja como avatar de la cuenta y devuelve su URL
  /// publica.
  ///
  /// El archivo va al bucket `avatares`, dentro de la carpeta de la cuenta
  /// (`auth.uid()`), que es lo que exige la politica de Storage. La fila
  /// guarda la ruta; la URL se arma al leer.
  ///
  /// Lanza [RepositoryException] si falta aplicar la migracion 16.
  Future<String> actualizarAvatar(
    int idPsicologo, {
    required List<int> bytes,
    required String extension,
  });

  /// Citas de la agenda.
  Future<List<Cita>> agenda(
    int idPsicologo, {
    DateTime? desde,
    DateTime? hasta,
    bool soloPendientes = false,
  });

  /// Ficha clinica de una cita, o `null` si todavia no se escribio.
  Future<FichaClinica?> fichaDeCita(int idCita);

  /// Guarda (crea o actualiza) la ficha de una cita.
  Future<void> guardarFicha(FichaClinica ficha);

  /// Alertas clinicas.
  Future<List<Alerta>> alertas(int idPsicologo, {bool soloAbiertas = true});

  /// Cambia el estado de una cita.
  ///
  /// La base ya lo permite (`cita_update` y `GRANT UPDATE`): no hay RLS nueva.
  /// Lanza [RepositoryException] si la RLS deja el UPDATE en cero filas.
  Future<void> cambiarEstadoCita(int idCita, EstadoCita estado);

  /// Cambia el estado de una alerta: `ATENDIDA` o `DESCARTADA`.
  ///
  /// Es la unica escritura que hace la app sobre `alerta`. No existe ninguna
  /// otra: las alertas las crea el trigger de la base y el psicologo no las
  /// edita, solo las cierra.
  Future<void> cambiarEstadoAlerta(int idAlerta, EstadoAlerta estado);

  /// Mensajes del hilo privado entre el psicologo y un paciente.
  ///
  /// El hilo es unico por par: no hay que abrirlo ni crearlo antes.
  Future<List<MensajeChat>> mensajesChat(int idPsicologo, int idPaciente);

  /// Envia un mensaje al hilo del paciente.
  ///
  /// La base decide quien puede escribir con la RLS; si deja el INSERT en cero
  /// filas se lanza [RepositoryException].
  Future<void> enviarMensajeChat({
    required int idPsicologo,
    required int idPaciente,
    required String texto,
  });

  /// Escucha mensajes nuevos del hilo y devuelve la funcion para cancelar.
  Future<void Function()> escucharChat(
    int idPsicologo,
    int idPaciente,
    void Function() alCambiar,
  );

  /// Registros diarios de animo de los pacientes del psicologo.
  ///
  /// No hace falta filtrar por paciente: la RLS de `seguimiento_diario` solo
  /// deja ver los registros de quien tiene cita con el psicologo.
  Future<List<SeguimientoDiario>> seguimientoDePacientes({int dias = 7});

  /// Tareas terapeuticas asignadas por el psicologo.
  Future<List<TareaRecomendada>> tareas(int idPsicologo);

  /// Franjas disponibles futuras del psicologo.
  Future<List<({DateTime inicio, DateTime fin})>> disponibilidadFutura(
    int idPsicologo, {
    int dias = 28,
  });

  /// Reemplaza la agenda futura sin tocar las citas ya reservadas.
  Future<void> guardarDisponibilidad(
    int idPsicologo,
    List<({DateTime inicio, DateTime fin})> slots,
  );

  /// Guarda la tarifa base del psicologo.
  Future<void> actualizarTarifaBase(int idPsicologo, num tarifa);

  /// Asigna un instrumento al paciente como tarea terapeutica.
  ///
  /// El psicologo no aplica los tests: crea una fila en `tarea_recomendada` y
  /// el paciente lo completa desde su portal. Requiere la politica de INSERT
  /// de la migracion 22.
  Future<void> asignarTestComoTarea({
    required int idPsicologo,
    required int idPaciente,
    required String instrumento,
  });

  /// Guarda el resultado de un instrumento aplicado en una cita.
  ///
  /// Escribe en `evaluacion_paciente` (migracion 21): una fila por cita.
  Future<void> guardarEvaluacionTest(EvaluacionTest evaluacion);

  /// Pide a la IA la sugerencia de una sesion a partir del test.
  ///
  /// La llamada va a la Edge Function `analisis-test`, que guarda la clave de
  /// Gemini del lado del servidor y aplica el tope diario.
  Future<AnalisisIa> analizarTestConIa({
    required EvaluacionTest evaluacion,
    required int idPsicologo,
    required int maximo,
    String? nota,
  });

  /// Analisis ya guardados de una cita, el mas reciente primero.
  Future<List<AnalisisIa>> analisisDeCita(int idCita);
}

/// Resuelve que fuente de datos usa la app.
///
/// En produccion devuelve el repositorio real. En tests se inyecta un doble
/// con [override].
class PsicologoData {
  const PsicologoData._();

  static PsicologoDataSource? _override;

  static PsicologoDataSource resolver() =>
      _override ?? PsicologoRepository();

  /// Fuente de datos para los tests. `null` restaura la real.
  ///
  /// Es global a proposito: el login navega con `Navigator` y no hay forma de
  /// pasar un argumento por la cadena de rutas. Un global con metodo para
  /// limpiarlo es peor que un inyector limpio, pero es honesto sobre lo que
  /// hace y no deja estado colado entre tests si se limpia en `tearDown`.
  @visibleForTesting
  static set override(PsicologoDataSource? fuente) => _override = fuente;
}