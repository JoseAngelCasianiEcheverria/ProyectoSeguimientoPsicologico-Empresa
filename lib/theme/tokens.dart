/// Contrato de diseño de Mindjora, transcrito desde `design/design_tokens.json`.
///
/// Regla del proyecto: ningún color, radio ni medida se escribe a mano en una
/// pantalla. Todo sale de aquí.
///
/// Si un valor de este archivo no coincide con el contrato, el problema está
/// aquí, no en la pantalla. No editar este archivo para acomodar una vista.
///
/// Fuente del contrato: `design/design_tokens.json`, a su vez extraído del
/// export de Figma. Verificable con `python design/extract_tokens.py`.
library;

import 'package:flutter/material.dart';

/// Paleta base del sistema.
abstract final class AppColors {
  const AppColors._();

  static const Color surface = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFF4F5F2);
  static const Color backgroundAlt = Color(0xFFF9FAF7);

  static const Color brand = Color(0xFF2F5D50);
  static const Color brandDark = Color(0xFF244B41);
  static const Color inkBlue = Color(0xFF3E5A72);

  static const Color border = Color(0xFFD0D4CC);
  static const Color borderDisabled = Color(0xFFE0E4DB);

  static const Color backgroundSoft = Color(0xFFEEF0EA);
  static const Color backgroundSoft2 = Color(0xFFECF2ED);

  static const Color textPrimary = Color(0xFF24313A);
  static const Color textStrong = Color(0xFF191C1B);
  static const Color textSecondary = Color(0xFF68777A);
  static const Color textSecondaryAlt = Color(0xFF4F5A61);
  static const Color textSecondaryAlt2 = Color(0xFF4A5560);
  static const Color textPlaceholder = Color(0xFF707B82);
  static const Color textPlaceholderAlt = Color(0xFF9CA3AF);
}

/// Colores con significado. El rojo puro está reservado para una sola cosa:
/// destructive/purge. Todo lo demás usa arcilla o ámbar.
abstract final class AppSemanticColors {
  const AppSemanticColors._();

  static const Color criticalBg = Color(0xFFF6EFEC);
  static const Color criticalFg = Color(0xFF8C5A4A);

  static const Color warningBg = Color(0xFFFAF6EE);
  static const Color warningFg = Color(0xFFA8823C);

  static const Color successBg = Color(0xFFEDF3EE);
  static const Color successFg = Color(0xFF6E8B72);

  static const Color purge = Color(0xFFBA1A1A);

  static const List<Color> chartPrimary = <Color>[
    Color(0xFF10B981),
    Color(0xFF34D399),
    Color(0xFF059669),
    Color(0xFF047857),
  ];

  static const List<Color> chartSecondary = <Color>[
    Color(0xFFF59E0B),
    Color(0xFFFBBF24),
    Color(0xFF92400E),
    Color(0xFFB45309),
  ];

  static const Color destructive = Color(0xFFA07869);
  static const Color destructiveStrong = Color(0xFF8C5A4A);
}

/// Escala tipográfica del contrato.
///
/// Dos familias únicamente: Literata para títulos, Inter para interfaz.
/// Cualquier otra fuente es un error de diseño.
abstract final class AppTypography {
  const AppTypography._();

  static const String displayFamily = 'Literata';
  static const String interfaceFamily = 'Inter';

  static const TextStyle display = TextStyle(
    fontFamily: displayFamily,
    fontSize: 24,
    height: 32 / 24,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle h1 = TextStyle(
    fontFamily: displayFamily,
    fontSize: 26,
    height: 34 / 26,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: displayFamily,
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle h3 = TextStyle(
    fontFamily: displayFamily,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle h4 = TextStyle(
    fontFamily: interfaceFamily,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodyLg = TextStyle(
    fontFamily: interfaceFamily,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  static const TextStyle body = TextStyle(
    fontFamily: interfaceFamily,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: interfaceFamily,
    fontSize: 11,
    height: 16 / 11,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  static const TextStyle micro = TextStyle(
    fontFamily: interfaceFamily,
    fontSize: 10,
    height: 14 / 10,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// El contrato dice `letter-spacing: tracked` sin dar el número. 0.8 es el
  /// valor habitual para un overline en mayúsculas de 11 px. Si el diseño lo
  /// confirma con otro número, se cambia aquí y en ningún otro lado.
  static const TextStyle overline = TextStyle(
    fontFamily: interfaceFamily,
    fontSize: 11,
    height: 14 / 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.8,
    color: AppColors.textSecondary,
  );
}

abstract final class AppRadii {
  const AppRadii._();

  static const double pill = 2;
  static const double chip = 3;
  static const double standard = 4;
  static const double full = 9999;
}

/// Escala de espaciado en múltiplos de 4.
///
/// El contrato de Figma no define un token de espaciado: define medidas de
/// componente. Estos valores se derivan de esas medidas (alto de botón 48, alto
/// de barra de progreso 8, padding horizontal de input 14.5) y de una retícula
/// de 4. Si aparece una medida nueva en el export, se agrega aquí.
abstract final class AppSpacing {
  const AppSpacing._();

  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Padding horizontal de los campos de formulario, del contrato.
  static const double inputPaddingH = 14.5;
}

/// Medidas de componentes, del contrato.
abstract final class AppComponentMetrics {
  const AppComponentMetrics._();

  static const double buttonHeight = 48;
  static const double inputHeight = 48;
  static const double toggleWidth = 44;
  static const double toggleHeight = 24;
  static const double toggleThumbInset = 18;
  static const double radioSize = 13;
  static const double radioBorderWidth = 1;
  static const double progressHeight = 8;
  static const double bottomNavItems = 4;
  static const double bottomNavHeightMin = 56;
  static const double bottomNavHeightMax = 95;
}

/// Sombras del contrato, traducidas de CSS a Flutter.
abstract final class AppShadows {
  const AppShadows._();

  static const List<BoxShadow> avatar = <BoxShadow>[
    BoxShadow(offset: Offset(0, 1), blurRadius: 2, color: Color(0x0D000000)),
  ];

  static const List<BoxShadow> header = <BoxShadow>[
    BoxShadow(offset: Offset(0, 1), blurRadius: 8, color: Color(0x0A000000)),
  ];

  static const List<BoxShadow> bottomNav = <BoxShadow>[
    BoxShadow(offset: Offset(0, -2), blurRadius: 12, color: Color(0x0D334155)),
  ];

  static const List<BoxShadow> badgeRing = <BoxShadow>[
    BoxShadow(offset: Offset.zero, blurRadius: 0, spreadRadius: 2, color: AppColors.backgroundAlt),
  ];
}

/// Medidas de layout que el export de Figma impone.
abstract final class AppLayout {
  const AppLayout._();

  static const double baseWidth = 390;
  static const bool responsive = true;
  static const bool requiresScroll = true;

  /// Altura máxima fija detectada en el export. Ninguna pantalla debe tener
  /// una altura fija: en Flutter corresponde a `CustomScrollView`.
  static const double maxFixedHeightInExport = 2100;
}