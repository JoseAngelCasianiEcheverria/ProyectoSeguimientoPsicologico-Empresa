import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Muestra un aviso flotante, reemplazando el que estuviera visible.
void mostrarAviso(BuildContext context, String mensaje, {Color? color}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(mensaje),
        behavior: SnackBarBehavior.floating,
        backgroundColor: color ?? AppColors.textPrimary,
      ),
    );
}
