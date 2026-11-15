import 'package:flutter/foundation.dart';

/// Un mensaje del chat privado entre el psicologo y un paciente.
///
/// No hay cifrado extremo a extremo: el contenido viaja y se guarda cifrado
/// por Supabase, y la RLS limita quien lo lee. El servidor si puede leerlo.
@immutable
class MensajeChat {
  const MensajeChat({
    required this.id,
    required this.autorId,
    required this.texto,
    required this.fecha,
  });

  final int id;

  /// `usuario.id_usuario` de quien escribio: el psicologo o el paciente.
  final int autorId;

  final String texto;
  final DateTime fecha;

  factory MensajeChat.desdeFila(Map<String, dynamic> fila) {
    final fechaCruda = fila['fecha_envio'] as String?;
    if (fechaCruda == null) {
      throw const FormatException('El mensaje vino sin fecha_envio');
    }
    return MensajeChat(
      id: (fila['id_mensaje'] as num).toInt(),
      autorId: (fila['autor_id'] as num).toInt(),
      texto: fila['texto'] as String? ?? '',
      fecha: DateTime.parse(fechaCruda).toLocal(),
    );
  }

  @override
  String toString() => 'MensajeChat($id, autor=$autorId)';
}
