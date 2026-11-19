/// Campo de texto del sistema.
///
/// Alto de 48, borde de 1 px sobre `AppColors.border` y padding horizontal de
/// 14.5, según el contrato.
///
/// [fieldKey] va sobre el `TextField`, no sobre el contenedor. Es lo que
/// permite que las pruebas de widget hagan `enterText` sobre `fieldKey` y que
/// ese texto llegue al campo real.
library;

import 'package:flutter/material.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

class AppInput extends StatelessWidget {
  const AppInput({
    required this.label,
    super.key,
    this.controller,
    this.fieldKey,
    this.hintText,
    this.helperText,
    this.errorText,
    this.obscureText = false,
    this.enabled = true,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.onToggleObscure,
    this.maxLines = 1,
    this.autofillHints,
    this.focusNode,
    this.suffixIcon,
    this.background,
  });

  final String label;
  final TextEditingController? controller;

  /// Clave del `TextField` interno, para pruebas y para `FocusScope`.
  final Key? fieldKey;

  final String? hintText;
  final String? helperText;
  final String? errorText;
  final bool obscureText;
  final bool enabled;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onToggleObscure;
  final int maxLines;
  final Iterable<String>? autofillHints;
  final FocusNode? focusNode;
  final Widget? suffixIcon;

  /// Fondo alterno del contrato (`#F4F5F2`) para contextos de agrupamiento.
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: fieldKey,
      controller: controller,
      obscureText: obscureText,
      enabled: enabled,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      maxLines: obscureText ? 1 : maxLines,
      autofillHints: autofillHints,
      focusNode: focusNode,
      style: AppTypography.body,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        helperText: helperText,
        errorText: errorText,
        fillColor: background ?? AppColors.surface,
        suffixIcon: suffixIcon,
      ),
    );
  }
}

/// Campo de texto multilínea, para notas clínicas y planes terapéuticos.
class AppTextArea extends StatelessWidget {
  const AppTextArea({
    required this.label,
    super.key,
    this.controller,
    this.fieldKey,
    this.hintText,
    this.errorText,
    this.enabled = true,
    this.onChanged,
    this.minLines = 3,
    this.maxLines = 8,
  });

  final String label;
  final TextEditingController? controller;
  final Key? fieldKey;
  final String? hintText;
  final String? errorText;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final int minLines;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: fieldKey,
      controller: controller,
      enabled: enabled,
      onChanged: onChanged,
      keyboardType: TextInputType.multiline,
      minLines: minLines,
      maxLines: maxLines,
      style: AppTypography.body,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        errorText: errorText,
        alignLabelWithHint: true,
      ),
    );
  }
}

/// Interruptor del sistema: 44 x 24, apagado en `AppColors.border` y encendido
/// en `AppColors.brand`.
class AppToggle extends StatelessWidget {
  const AppToggle({
    required this.value,
    required this.onChanged,
    super.key,
    this.label,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final interruptor = SizedBox(
      width: AppComponentMetrics.toggleWidth,
      height: AppComponentMetrics.toggleHeight,
      child: FittedBox(
        fit: BoxFit.fill,
        child: Switch(value: value, onChanged: onChanged),
      ),
    );

    if (label == null) {
      return interruptor;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        interruptor,
        const SizedBox(width: AppSpacing.sm),
        Text(label!, style: AppTypography.body),
      ],
    );
  }
}