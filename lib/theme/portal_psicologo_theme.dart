/// Paleta, formas y sombras propias del portal del psicologo.
///
/// Vive aparte de `tokens.dart` a proposito: el resto de la app conserva su
/// contrato y este rediseno se puede revertir borrando este archivo y
/// devolviendo `psychologist_home_screen.dart` a su version anterior.
library;

import 'package:flutter/material.dart';

abstract final class PortalColors {
  /// Fondo calido de la pantalla. Mas suave que el gris del contrato.
  static const Color canvas = Color(0xFFF6F3EC);
  static const Color surface = Color(0xFFFFFFFF);

  static const Color ink = Color(0xFF1E2E2A);
  static const Color inkSoft = Color(0xFF5B6A65);

  static const Color forest = Color(0xFF1F4D43);
  static const Color forestDeep = Color(0xFF163B33);
  static const Color sage = Color(0xFFDDE8DE);
  static const Color sageSoft = Color(0xFFEDF3EE);
  static const Color cream = Color(0xFFF7F2E6);

  static const Color sand = Color(0xFFF2E7D3);
  static const Color clay = Color(0xFFB9613E);
  static const Color claySoft = Color(0xFFF8E6DC);

  /// Rojo clinico para alertas. Contraste >= 5:1 sobre `claySoft`.
  static const Color alertFg = Color(0xFF8E3B22);

  static const Color line = Color(0xFFE5E0D4);
}

abstract final class PortalShape {
  static const double card = 22;
  static const double hero = 28;
  static const double chip = 999;
}

abstract final class PortalShadows {
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x141E2E2A),
      blurRadius: 18,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> hero = [
    BoxShadow(
      color: Color(0x331F4D43),
      blurRadius: 26,
      offset: Offset(0, 14),
    ),
  ];

  static const List<BoxShadow> nav = [
    BoxShadow(
      color: Color(0x1F1E2E2A),
      blurRadius: 24,
      offset: Offset(0, 10),
    ),
  ];
}

/// Ajustes de tema que solo aplican dentro del portal.
///
/// Se apoya en el tema global (tipografias del contrato) y cambia solo color
/// primario y formas de boton.
ThemeData portalTheme(BuildContext context) {
  final base = Theme.of(context);
  final scheme = base.colorScheme.copyWith(
    primary: PortalColors.forest,
    secondary: PortalColors.clay,
    surface: PortalColors.surface,
    error: PortalColors.alertFg,
  );
  final radius = BorderRadius.circular(PortalShape.chip);

  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: PortalColors.canvas,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: PortalColors.forest,
        foregroundColor: PortalColors.cream,
        minimumSize: const Size(0, 48),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: PortalColors.forest,
        side: BorderSide(color: PortalColors.forest.withValues(alpha: .35)),
        minimumSize: const Size(0, 44),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: PortalColors.forest,
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    ),
  );
}
