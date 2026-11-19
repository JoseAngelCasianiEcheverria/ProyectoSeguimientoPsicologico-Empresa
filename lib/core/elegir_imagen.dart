import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mindjora_clinica/crop_foto_screen.dart';

/// Abre la galeria, deja ajustar el recorte y devuelve el PNG resultante.
///
/// Devuelve `null` si se cancela en cualquiera de los dos pasos. Vive fuera de
/// la pantalla de perfil para que los tests inyecten otra funcion y no
/// dependan del plugin del sistema.
///
/// En web `image_picker` entrega un `XFile` que apunta a una URL `blob:` y
/// `readAsBytes` la descarga con fetch. Por eso la CSP de `web/index.html`
/// tiene que permitir `connect-src blob:`; sin eso el navegador la bloquea y
/// se ve "No se pudo abrir la galeria".
Future<Uint8List?> elegirFotoPerfil(BuildContext context) async {
  final archivo = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    // Se pide mas resolucion de la que se sube: al recortar y hacer zoom
    // sobra margen. El PNG final lo produce el marco de recorte.
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 88,
  );
  if (archivo == null) return null;

  final bytes = await archivo.readAsBytes();
  if (!context.mounted || bytes.isEmpty) return null;

  return Navigator.of(context).push<Uint8List>(
    MaterialPageRoute<Uint8List>(
      fullscreenDialog: true,
      builder: (_) => CropFotoScreen(bytes: bytes),
    ),
  );
}
