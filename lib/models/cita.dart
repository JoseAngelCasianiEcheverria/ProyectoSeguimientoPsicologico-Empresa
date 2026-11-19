import 'package:flutter/foundation.dart';

import '../core/join_reader.dart';

/// Como se realiza la atencion.
///
/// Refleja el enum de la base `public.tipo_modalidad`. La app muestra
/// "Presencial" y "Teleconsulta" como texto, pero los valores internos son los
/// del enum: no inventar variantes.
enum TipoModalidad {
  presencial('PRESENCIAL', 'Presencial'),
  teleconsulta('TELECONSULTA', 'Teleconsulta'),
  video('VIDEO', 'Videollamada');

  const TipoModalidad(this.valorBase, this.etiqueta);

  /// Valor exacto que espera la columna `cita.modalidad`.
  final String valorBase;

  /// Texto que ve la persona.
  final String etiqueta;

  static TipoModalidad desdeBase(String valor) {
    return values.firstWhere(
      (v) => v.valorBase == valor,
      orElse: () => throw FormatException('Modalidad desconocida: $valor'),
    );
  }
}

/// Estado de una cita.
///
/// **Ojo con el nombre.** La app muestra "Realizada". El enum de la base se
/// llama `COMPLETADA`, no `REALIZADA`. Si se escribe `realizada` aqui y se
/// manda a la base, el CHECK `cita_estado_valido` la rechaza.
///
/// Valores admitidos por `cita_estado_valido`:
/// PENDIENTE, CONFIRMADA, CANCELADA, COMPLETADA.
enum EstadoCita {
  pendiente('PENDIENTE', 'Por confirmar'),
  confirmada('CONFIRMADA', 'Confirmada'),
  cancelada('CANCELADA', 'Cancelada'),
  completada('COMPLETADA', 'Realizada');

  const EstadoCita(this.valorBase, this.etiqueta);

  final String valorBase;

  /// Texto visible. `completada` se muestra como "Realizada" porque es el
  /// termino que usa el resto de la app.
  final String etiqueta;

  /// `true` si la cita ocupa el horario: el indice unico parcial
  /// `uq_cita_slot` solo cubre estos dos estados.
  bool get ocupaSlot =>
      this == EstadoCita.pendiente || this == EstadoCita.confirmada;

  static EstadoCita desdeBase(String valor) {
    return values.firstWhere(
      (v) => v.valorBase == valor,
      orElse: () => throw FormatException('Estado de cita desconocido: $valor'),
    );
  }
}

/// Disponibilidad de un horario.
///
/// **Ojo con el nombre.** No existe "OCUPADA" en la base. Los unicos valores
/// validos son `DISPONIBLE` y `NO_DISPONIBLE`. "Ocupado" es como lo muestra la
/// app, no como se guarda.
enum EstadoDisponibilidad {
  disponible('DISPONIBLE', 'Disponible'),
  noDisponible('NO_DISPONIBLE', 'Ocupado');

  const EstadoDisponibilidad(this.valorBase, this.etiqueta);

  final String valorBase;
  final String etiqueta;

  static EstadoDisponibilidad desdeBase(String valor) {
    return values.firstWhere(
      (v) => v.valorBase == valor,
      orElse: () => throw FormatException('Estado de disponibilidad desconocido: $valor'),
    );
  }
}

/// Una cita de la agenda.
@immutable
class Cita {
  const Cita({
    required this.id,
    required this.idPaciente,
    required this.idPsicologo,
    required this.fechaHora,
    required this.estado,
    required this.modalidad,
    this.motivoConsulta,
    this.nombrePaciente,
  });

  final int id;
  final int idPaciente;
  final int idPsicologo;
  final DateTime fechaHora;
  final EstadoCita estado;
  final TipoModalidad modalidad;
  final String? motivoConsulta;

  /// Nombre del paciente, cuando la consulta vino con el join.
  ///
  /// Vive en `usuario.nombre`, no en `cita`. Por eso es opcional: una consulta
  /// sin join devuelve `null` y la pantalla lo tiene que manejar.
  final String? nombrePaciente;

  /// `true` si la cita todavia no ocurrio.
  bool esFutura({DateTime? ahora}) =>
      fechaHora.isAfter(ahora ?? DateTime.now());

  /// Lee el mapa de filas que devuelve PostgREST.
  ///
  /// `fecha_hora` llega como ISO-8601 en UTC. Se convierte a hora local para
  /// que "en 30 minutos" calcule bien sin ajuste manual.
  factory Cita.desdeFila(Map<String, dynamic> fila) {
    final fechaCruda = fila['fecha_hora'] as String?;
    if (fechaCruda == null) {
      throw const FormatException('La cita vino sin fecha_hora');
    }
    final fecha = DateTime.parse(fechaCruda);
    return Cita(
      id: fila['id_cita'] as int,
      idPaciente: fila['id_paciente'] as int,
      idPsicologo: fila['id_psicologo'] as int,
      fechaHora: fecha.toLocal(),
      estado: EstadoCita.desdeBase(fila['estado_cita'] as String? ?? 'PENDIENTE'),
      modalidad: TipoModalidad.desdeBase(
        fila['modalidad'] as String? ?? 'PRESENCIAL',
      ),
      motivoConsulta: fila['motivo_consulta'] as String?,
      // El nombre viene por un join de dos saltos: cita -> paciente -> usuario.
      nombrePaciente: leerNombrePaciente(fila),
    );
  }

  @override
  String toString() => 'Cita($id, $nombrePaciente, $fechaHora, $estado)';
}