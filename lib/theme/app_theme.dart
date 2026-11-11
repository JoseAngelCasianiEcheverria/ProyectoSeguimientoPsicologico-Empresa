/// `ThemeData` de la aplicación, construido íntegramente desde `tokens.dart`.
///
/// Ningún color ni medida se escribe aquí. Si hace falta un valor que no está
/// en el contrato, se agrega al contrato primero.
library;

import 'package:flutter/material.dart';

import 'tokens.dart';

abstract final class AppTheme {
  const AppTheme._();

  static const ColorScheme _scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.brand,
    onPrimary: AppColors.surface,
    primaryContainer: AppColors.backgroundSoft2,
    onPrimaryContainer: AppColors.brandDark,
    secondary: AppColors.inkBlue,
    onSecondary: AppColors.surface,
    error: AppSemanticColors.purge,
    onError: AppColors.surface,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    onSurfaceVariant: AppColors.textSecondary,
    outline: AppColors.border,
    outlineVariant: AppColors.borderDisabled,
  );

  static const TextTheme _textTheme = TextTheme(
    displaySmall: AppTypography.display,
    headlineLarge: AppTypography.h1,
    headlineMedium: AppTypography.h2,
    titleLarge: AppTypography.h3,
    titleMedium: AppTypography.h4,
    bodyLarge: AppTypography.bodyLg,
    bodyMedium: AppTypography.body,
    bodySmall: AppTypography.caption,
    labelSmall: AppTypography.micro,
  );

  /// Borde de campo y botón del contrato: 1 px sobre `AppColors.border`.
  static const OutlineInputBorder _inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(AppRadii.standard)),
    borderSide: BorderSide(color: AppColors.border),
  );

  static const OutlineInputBorder _inputBorderFocused = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(AppRadii.standard)),
    borderSide: BorderSide(color: AppColors.brand, width: 1.5),
  );

  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      colorScheme: _scheme,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      textTheme: _textTheme,
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.backgroundAlt,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.h3,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        elevation: 0,
        indicatorColor: AppColors.backgroundSoft2,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return AppTypography.caption.copyWith(
            color: selected ? AppColors.brand : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppColors.brand : AppColors.textSecondary,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.inputPaddingH,
          vertical: 14,
        ),
        border: _inputBorder,
        enabledBorder: _inputBorder,
        focusedBorder: _inputBorderFocused,
        errorBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.standard)),
          borderSide: BorderSide(color: AppSemanticColors.purge),
        ),
        focusedErrorBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.standard)),
          borderSide: BorderSide(color: AppSemanticColors.purge, width: 1.5),
        ),
        disabledBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.standard)),
          borderSide: BorderSide(color: AppColors.borderDisabled),
        ),
        labelStyle: AppTypography.body,
        hintStyle: AppTypography.body.copyWith(color: AppColors.textPlaceholder),
        errorStyle: AppTypography.caption.copyWith(color: AppSemanticColors.purge),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          // Size(0, 48) y NO Size.fromHeight(48): este ultimo es
          // Size(double.infinity, 48) y fuerza ancho infinito cuando el
          // contexto no acota el ancho. En escritorio eso rompe el layout.
          minimumSize: const Size(0, AppComponentMetrics.buttonHeight),
          backgroundColor: AppColors.brand,
          foregroundColor: AppColors.surface,
          disabledBackgroundColor: AppColors.borderDisabled,
          disabledForegroundColor: AppColors.textPlaceholder,
          textStyle: AppTypography.h4,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppRadii.standard)),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          // Ver la nota de arriba: Size.fromHeight fuerza ancho infinito.
          minimumSize: const Size(0, AppComponentMetrics.buttonHeight),
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.border),
          textStyle: AppTypography.h4,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppRadii.standard)),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.brand,
          textStyle: AppTypography.h4,
        ),
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: AppColors.backgroundSoft,
        labelStyle: AppTypography.caption,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.chip)),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.brand,
        linearTrackColor: AppColors.backgroundSoft,
        linearMinHeight: AppComponentMetrics.progressHeight,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          return states.contains(WidgetState.selected)
              ? AppColors.surface
              : AppColors.textPlaceholder;
        }),
        trackColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          return states.contains(WidgetState.selected)
              ? AppColors.brand
              : AppColors.border;
        }),
      ),
    );
  }
}