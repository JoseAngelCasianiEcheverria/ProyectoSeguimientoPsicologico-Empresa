import 'package:flutter/foundation.dart';

import '../core/join_reader.dart';
import 'alerta_tipo.dart';
import 'severidad.dart';

export 'alerta_tipo.dart';
export 'severidad.dart';

/// Una alerta clinica.
///
/// La crea el trigger de la base. La app solo las lee y cambia su estado.
@immutable
class Alerta {
  const Alerta({
    required this.id,
    required this.idPaciente,
    required this.tipo,
    required this.severidad,
    required this.estado,
    required this.motivo,
    required this.fechaAlerta,
    this.idPsicologo,
    this.nombrePaciente,
  });

  final int id;
  final int idPaciente;

  /// Puede venir nulo: el trigger lo resuelve de la cita mas reciente del
  /// paciente, y un paciente sin citas no tiene de donde sacarlo.
  final int? idPsicologo;
  final TipoAlerta tipo;
  final Severidad severidad;
  final EstadoAlerta estado;

  /// Texto que escribio el trigger. Ejemplo: "Caida del 48% frente a la media
  /// de 7 dias (68 -> 35)".
  final String motivo;
  final DateTime fechaAlerta;
  final String? nombrePaciente;

  bool get abierta => estado == EstadoAlerta.abierta;

  /// El motivo que escribe el trigger, explicado sin formula.
  ///
  /// La base guarda textos como "Caida del 48% frente a la media de 7 dias
  /// (68 -> 35)." o "Animo bajo en 3 dias consecutivos (ultimo registro: 18
  /// de 100).". Aqui se traducen a una frase que se entiende sin conocer la
  /// regla. Si el texto no es de esos dos formatos, se muestra tal cual.
  String get motivoClaro {
    final caida = RegExp(
      r'Caida del (\d+)% frente a la media de (\d+) dias \((\d+) -> (\d+)\)',
    ).firstMatch(motivo);
    if (caida != null) {
      final porcentaje = caida.group(1);
      final dias = caida.group(2);
      final antes = caida.group(3);
      final ahora = caida.group(4);
      return 'Su ánimo bajó $porcentaje % respecto a su promedio de los '
          'últimos $dias días: pasó de $antes a $ahora puntos sobre 100.';
    }

    final bajo = RegExp(
      r'Animo bajo en (\d+) dias consecutivos '
      r'\(ultimo registro: (\d+) de 100\)',
    ).firstMatch(motivo);
    if (bajo != null) {
      final dias = bajo.group(1);
      final nivel = bajo.group(2);
      return 'Tuvo $dias días seguidos con ánimo bajo. El último registro '
          'fue de $nivel puntos sobre 100.';
    }

    return motivo;
  }

  factory Alerta.desdeFila(Map<String, dynamic> fila) {
    final fechaCruda = fila['fecha_alerta'] as String?;
    if (fechaCruda == null) {
      throw const FormatException('La alerta vino sin fecha_alerta');
    }
    return Alerta(
      id: fila['id_alerta'] as int,
      idPaciente: fila['id_paciente'] as int,
      idPsicologo: fila['id_psicologo'] as int?,
      tipo: TipoAlerta.desdeBase(fila['tipo_alerta'] as String),
      severidad: Severidad.desdeBase(fila['severidad'] as String),
      estado: EstadoAlerta.desdeBase(fila['estado'] as String),
      motivo: fila['motivo'] as String? ?? '',
      fechaAlerta: DateTime.parse(fechaCruda).toLocal(),
      // Join de dos saltos: alerta -> paciente -> usuario.
      nombrePaciente: leerNombrePaciente(fila),
    );
  }

  @override
  String toString() => 'Alerta($id, $tipo, $severidad, $nombrePaciente)';
}

/// Registro diario de animo del paciente.
///
/// Alimenta el motor de alertas: son las filas que el trigger examina.
@immutable
class SeguimientoDiario {
  const SeguimientoDiario({
    required this.id,
    required this.idPaciente,
    required this.fecha,
    required this.nivelAnimo,
    this.comentarios,
    this.esCritico = false,
  });

  final int id;
  final int idPaciente;
  final DateTime fecha;

  /// De 0 a 100, validado por el CHECK `ck_seguimiento_animo`.
  final int? nivelAnimo;
  final String? comentarios;
  final bool esCritico;

  /// El trigger considera "bajo" cualquier valor por debajo de 20.
  bool get esBajo => (nivelAnimo ?? 100) < 20;

  factory SeguimientoDiario.desdeFila(Map<String, dynamic> fila) {
    final fechaCruda = fila['fecha'] as String?;
    if (fechaCruda == null) {
      throw const FormatException('El seguimiento vino sin fecha');
    }
    return SeguimientoDiario(
      id: fila['id_registro'] as int,
      idPaciente: fila['id_paciente'] as int,
      fecha: DateTime.parse(fechaCruda),
      nivelAnimo: fila['nivel_animo'] as int?,
      comentarios: fila['comentarios'] as String?,
      esCritico: fila['es_critico'] as bool? ?? false,
    );
  }

  @override
  String toString() => 'SeguimientoDiario($id, $fecha, nivel=$nivelAnimo)';
}