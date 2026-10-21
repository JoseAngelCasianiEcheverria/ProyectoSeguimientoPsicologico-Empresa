import 'package:flutter/foundation.dart';

/// Una tarea terapeutica recomendada.
///
/// La asigna el psicologo y la puede completar el paciente. Solo se necesitan
/// tres datos para el tablero de seguimiento: de quien es, que dice y cuando
/// se asigno.
///
/// **No lleva id.** La clave primaria de `tarea_recomendada` no aparece en
/// ninguna migracion de este repositorio (el esquema base no esta versionado),
/// y ademas no hace falta: para el tablero solo cuenta agrupar por paciente.
@immutable
class TareaRecomendada {
  const TareaRecomendada({
    required this.idPaciente,
    required this.descripcion,
    required this.fechaAsignacion,
    required this.completada,
    this.idPsicologo,
  });

  final int idPaciente;
  final int? idPsicologo;
  final String descripcion;
  final DateTime fechaAsignacion;
  final bool completada;

  /// `true` cuando la tarea sigue abierta.
  bool get pendiente => !completada;

  factory TareaRecomendada.desdeFila(Map<String, dynamic> fila) {
    final fechaCruda = fila['fecha_asignacion'] as String?;
    if (fechaCruda == null) {
      throw const FormatException('La tarea vino sin fecha_asignacion');
    }
    return TareaRecomendada(
      idPaciente: fila['id_paciente'] as int,
      idPsicologo: fila['id_psicologo'] as int?,
      descripcion: fila['descripcion'] as String? ?? '',
      fechaAsignacion: DateTime.parse(fechaCruda).toLocal(),
      completada: fila['completada'] as bool? ?? false,
    );
  }

  @override
  String toString() =>
      'TareaRecomendada($idPaciente, $descripcion, completada=$completada)';
}
