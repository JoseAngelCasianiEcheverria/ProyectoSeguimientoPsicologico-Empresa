import 'package:flutter/material.dart';

import 'widgets/app_toast.dart';

/// Muestra un aviso flotante, reemplazando el que estuviera visible.
///
/// Delegado en [showAppToast] para que todos los avisos de la app salgan del
/// componente del sistema de diseno. `color` se conserva para las pantallas que
/// ya fijaban un fondo propio.
void mostrarAviso(BuildContext context, String mensaje, {Color? color}) {
  if (color == null) {
    showAppToast(context, mensaje);
    return;
  }
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(mensaje),
        behavior: SnackBarBehavior.floating,
        backgroundColor: color,
      ),
    );
}
