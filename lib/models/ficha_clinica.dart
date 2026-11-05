import 'package:flutter/foundation.dart';

/// Ficha clinica de una cita (RF11).
///
/// Es 1:1 con la cita: `nota_clinica.id_cita` es unico. Una cita sin ficha
/// todavia no tiene fila; el repositorio devuelve `null` en ese caso.
@immutable
class FichaClinica {
  const FichaClinica({
    required this.idCita,
    this.notas = '',
    this.diagnosticoDefinitivo = '',
    this.planTerapeutico = '',
    this.actualizadoEn,
  });

  final int idCita;
  final String notas;
  final String diagnosticoDefinitivo;
  final String planTerapeutico;
  final DateTime? actualizadoEn;

  /// `true` si los tres campos estan vacios.
  bool get vacia =>
      notas.trim().isEmpty &&
      diagnosticoDefinitivo.trim().isEmpty &&
      planTerapeutico.trim().isEmpty;

  FichaClinica copyWith({
    String? notas,
    String? diagnosticoDefinitivo,
    String? planTerapeutico,
    DateTime? actualizadoEn,
  }) {
    return FichaClinica(
      idCita: idCita,
      notas: notas ?? this.notas,
      diagnosticoDefinitivo:
          diagnosticoDefinitivo ?? this.diagnosticoDefinitivo,
      planTerapeutico: planTerapeutico ?? this.planTerapeutico,
      actualizadoEn: actualizadoEn ?? this.actualizadoEn,
    );
  }

  factory FichaClinica.desdeFila(Map<String, dynamic> fila) {
    final fecha = fila['actualizado_en'] as String?;
    return FichaClinica(
      idCita: fila['id_cita'] as int,
      notas: fila['notas'] as String? ?? '',
      diagnosticoDefinitivo: fila['diagnostico_definitivo'] as String? ?? '',
      planTerapeutico: fila['plan_terapeutico'] as String? ?? '',
      actualizadoEn: fecha == null ? null : DateTime.parse(fecha).toLocal(),
    );
  }

  @override
  String toString() => 'FichaClinica($idCita)';
}
