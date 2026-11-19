import 'package:flutter/foundation.dart';

/// Una seccion de un formato de nota clinica.
@immutable
class SeccionNota {
  const SeccionNota({
    required this.clave,
    required this.titulo,
    required this.ayuda,
  });

  /// Letra con la que se conoce la seccion: S, O, A, P, B, I o R.
  final String clave;

  /// Nombre completo de la seccion.
  final String titulo;

  /// Que se espera escribir en ella.
  final String ayuda;
}

/// Formatos de documentacion clinica que puede elegir el psicologo.
///
/// SOAP: Subjetivo, Objetivo, Analisis, Plan.
/// BIRP: Conducta, Intervencion, Respuesta, Plan.
enum FormatoNota {
  soap(
    codigo: 'SOAP',
    titulo: 'Notas SOAP',
    descripcion:
        'Ordena la sesión en cuatro partes: Subjetivo, Objetivo, Análisis y '
        'Plan. Va de lo que cuenta la persona a lo que harás después.',
    secciones: <SeccionNota>[
      SeccionNota(
        clave: 'S',
        titulo: 'Subjetivo',
        ayuda: 'Lo que la persona cuenta: molestias, emociones y palabras que usa.',
      ),
      SeccionNota(
        clave: 'O',
        titulo: 'Objetivo',
        ayuda: 'Lo que tú observas: conducta, tono de voz, apariencia y hallazgos.',
      ),
      SeccionNota(
        clave: 'A',
        titulo: 'Análisis',
        ayuda: 'Tu lectura clínica y el diagnóstico de esta cita.',
      ),
      SeccionNota(
        clave: 'P',
        titulo: 'Plan',
        ayuda: 'Lo que sigue: tareas, próximos pasos y seguimiento acordado.',
      ),
    ],
  ),
  birp(
    codigo: 'BIRP',
    titulo: 'Notas BIRP',
    descripcion:
        'Ordena la sesión en cuatro partes: Conducta, Intervención, Respuesta '
        'y Plan. Va de lo que ocurrió a cómo respondió la persona.',
    secciones: <SeccionNota>[
      SeccionNota(
        clave: 'B',
        titulo: 'Conducta',
        ayuda: 'Lo que ocurrió o se observó durante la sesión.',
      ),
      SeccionNota(
        clave: 'I',
        titulo: 'Intervencion',
        ayuda: 'Qué técnica aplicaste y por qué.',
      ),
      SeccionNota(
        clave: 'R',
        titulo: 'Respuesta',
        ayuda: 'Cómo reaccionó la persona a esa intervención.',
      ),
      SeccionNota(
        clave: 'P',
        titulo: 'Plan',
        ayuda: 'Lo que sigue: tareas, próximos pasos y seguimiento acordado.',
      ),
    ],
  );

  const FormatoNota({
    required this.codigo,
    required this.titulo,
    required this.descripcion,
    required this.secciones,
  });

  final String codigo;
  final String titulo;
  final String descripcion;
  final List<SeccionNota> secciones;

  static FormatoNota desdeCodigo(String? codigo) {
    return FormatoNota.values.firstWhere(
      (formato) => formato.codigo == codigo?.toUpperCase(),
      orElse: () => FormatoNota.soap,
    );
  }
}

/// Ficha clinica de una cita (RF11).
///
/// Es 1:1 con la cita: `nota_clinica.id_cita` es unico. Una cita sin ficha
/// todavia no tiene fila; el repositorio devuelve `null` en ese caso.
@immutable
class FichaClinica {
  const FichaClinica({
    required this.idCita,
    this.formato = FormatoNota.soap,
    this.secciones = const <String, String>{},
    this.actualizadoEn,
  });

  /// Minimo de palabras que exige cada seccion para poder guardar.
  static const int minimoPalabrasPorSeccion = 30;

  final int idCita;
  final FormatoNota formato;

  /// Texto por clave de seccion: `S/O/A/P` o `B/I/R/P`.
  final Map<String, String> secciones;

  final DateTime? actualizadoEn;

  String seccion(String clave) => secciones[clave] ?? '';

  /// `true` si ninguna seccion tiene texto.
  bool get vacia => secciones.values.every((texto) => texto.trim().isEmpty);

  /// Cuenta palabras separadas por espacios, saltos de linea o tabs.
  static int contarPalabras(String texto) {
    final limpio = texto.trim();
    if (limpio.isEmpty) return 0;
    return limpio.split(RegExp(r'\s+')).length;
  }

  /// `true` si las cuatro secciones del formato llegan al minimo.
  bool get completa => formato.secciones.every(
        (seccion) =>
            contarPalabras(this.seccion(seccion.clave)) >=
            minimoPalabrasPorSeccion,
      );

  FichaClinica copyWith({
    FormatoNota? formato,
    Map<String, String>? secciones,
    DateTime? actualizadoEn,
  }) {
    return FichaClinica(
      idCita: idCita,
      formato: formato ?? this.formato,
      secciones: secciones ?? this.secciones,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    );
  }

  factory FichaClinica.desdeFila(Map<String, dynamic> fila) {
    final fecha = fila['actualizado_en'] as String?;
    final crudas = fila['secciones'];
    final secciones = <String, String>{};
    if (crudas is Map) {
      for (final entrada in crudas.entries) {
        final valor = entrada.value;
        if (valor is String && valor.trim().isNotEmpty) {
          secciones[entrada.key.toString()] = valor;
        }
      }
    }

    // Fichas anteriores a la migracion 20: se leen como SOAP sin inventar la
    // seccion que nunca existio (O).
    if (secciones.isEmpty) {
      final notas = fila['notas'] as String? ?? '';
      final diagnostico = fila['diagnostico_definitivo'] as String? ?? '';
      final plan = fila['plan_terapeutico'] as String? ?? '';
      if (notas.trim().isNotEmpty) secciones['S'] = notas;
      if (diagnostico.trim().isNotEmpty) secciones['A'] = diagnostico;
      if (plan.trim().isNotEmpty) secciones['P'] = plan;
    }

    return FichaClinica(
      idCita: fila['id_cita'] as int,
      formato: FormatoNota.desdeCodigo(fila['formato'] as String?),
      secciones: secciones,
      actualizadoEn: fecha == null ? null : DateTime.parse(fecha).toLocal(),
    );
  }

  @override
  String toString() => 'FichaClinica($idCita, ${formato.codigo})';
}
