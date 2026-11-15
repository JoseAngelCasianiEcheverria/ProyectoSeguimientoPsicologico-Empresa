/// Selector de una opcion del contrato: alto 48, borde de 1 px y radio 4.
///
/// Se apoya en el `InputDecorationTheme` y en `AppTypography`; aqui solo va la
/// estructura y las opciones.
library;

import 'package:flutter/material.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

class AppSelectOption<T> {
  const AppSelectOption({required this.value, required this.label});

  final T value;
  final String label;
}

class AppSelect<T> extends StatelessWidget {
  const AppSelect({
    required this.label,
    required this.options,
    super.key,
    this.value,
    this.onChanged,
    this.hint,
    this.fieldKey,
    this.enabled = true,
  });

  final String label;
  final List<AppSelectOption<T>> options;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final String? hint;
  final Key? fieldKey;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      key: fieldKey,
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, hintText: hint),
      icon: const Icon(
        Icons.expand_more_rounded,
        color: AppColors.textSecondary,
      ),
      style: AppTypography.body,
      dropdownColor: AppColors.surface,
      items: <DropdownMenuItem<T>>[
        for (final option in options)
          DropdownMenuItem<T>(
            value: option.value,
            child: Text(option.label, style: AppTypography.body),
          ),
      ],
      onChanged: enabled ? onChanged : null,
    );
  }
}
