/// Resultados de la bateria de tests y sugerencia de la IA.
///
/// `evaluacion_paciente` guarda el puntaje de una cita e `analisis_test_ia`
/// la sugerencia por sesion (migracion 21).
library;

/// Resultado de un instrumento aplicado en una cita.
class EvaluacionTest {
  const EvaluacionTest({
    required this.idCita,
    required this.idPaciente,
    required this.instrumento,
    required this.puntaje,
    this.respuestas = const <String, String>{},
  });

  final int idCita;
  final int idPaciente;
  final String instrumento;
  final int puntaje;

  /// Etiqueta de la opcion elegida, por numero de item.
  final Map<String, String> respuestas;
}

/// Sugerencia que devuelve la IA para una sesion.
class AnalisisIa {
  const AnalisisIa({
    required this.instrumento,
    required this.puntaje,
    required this.resumen,
    required this.sugerencias,
    required this.prioridad,
    this.creadoEn,
  });

  final String instrumento;
  final int puntaje;
  final String resumen;
  final List<String> sugerencias;

  /// `baja`, `media` o `alta`.
  final String prioridad;
  final DateTime? creadoEn;

  factory AnalisisIa.desdeFila(Map<String, dynamic> fila) {
    final sugerencia = fila['sugerencia'];
    final mapa = sugerencia is Map<String, dynamic>
        ? sugerencia
        : <String, dynamic>{};
    final lista = mapa['sugerencias'];
    return AnalisisIa(
      instrumento: (fila['instrumento'] as String?) ?? '',
      puntaje: (fila['puntaje'] as num?)?.toInt() ?? 0,
      resumen: (mapa['resumen'] as String?) ?? '',
      sugerencias: lista is List
          ? lista.map((valor) => valor.toString()).toList()
          : const <String>[],
      prioridad: (mapa['prioridad'] as String?) ?? 'media',
      creadoEn: fila['creado_en'] is String
          ? DateTime.tryParse(fila['creado_en'] as String)
          : null,
    );
  }

  /// `true` cuando la prioridad pide mirar el resultado antes de la sesion.
  bool get esUrgente => prioridad == 'alta';
}
