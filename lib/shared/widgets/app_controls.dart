/// Controles de seleccion del contrato.
///
/// El radio mide 13 px con borde de 1 px y punto interior cuando esta marcado.
/// La casilla no tiene medida en el contrato: se usa la de Material con los
/// colores de marca.
library;

import 'package:flutter/material.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

class AppRadio extends StatelessWidget {
  const AppRadio({
    required this.selected,
    super.key,
    this.onChanged,
    this.label,
    this.enabled = true,
  });

  final bool selected;
  final VoidCallback? onChanged;
  final String? label;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final marcado = InkWell(
      onTap: enabled ? onChanged : null,
      borderRadius: BorderRadius.circular(AppRadii.full),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: AppComponentMetrics.radioSize,
            height: AppComponentMetrics.radioSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
              border: Border.all(
                color: selected ? AppColors.brand : AppColors.border,
                width: AppComponentMetrics.radioBorderWidth,
              ),
            ),
            child: selected
                ? Center(
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.brand,
                      ),
                    ),
                  )
                : null,
          ),
          if (label != null) ...<Widget>[
            const SizedBox(width: AppSpacing.sm),
            Text(
              label!,
              style: AppTypography.body.copyWith(
                color: enabled
                    ? AppColors.textPrimary
                    : AppColors.textPlaceholderAlt,
              ),
            ),
          ],
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: marcado,
    );
  }
}

class AppCheck extends StatelessWidget {
  const AppCheck({
    required this.value,
    super.key,
    this.onChanged,
    this.label,
    this.enabled = true,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled && onChanged != null ? () => onChanged!(!value) : null,
      borderRadius: BorderRadius.circular(AppRadii.standard),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Checkbox(
            value: value,
            onChanged: enabled && onChanged != null
                ? (nuevo) => onChanged!(nuevo ?? false)
                : null,
            activeColor: AppColors.brand,
            side: const BorderSide(color: AppColors.border),
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          if (label != null) ...<Widget>[
            const SizedBox(width: AppSpacing.xs),
            Text(
              label!,
              style: AppTypography.body.copyWith(
                color: enabled
                    ? AppColors.textPrimary
                    : AppColors.textPlaceholderAlt,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
