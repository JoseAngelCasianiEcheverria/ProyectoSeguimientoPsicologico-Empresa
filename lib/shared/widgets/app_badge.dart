/// Etiqueta corta del contrato.
///
/// El export define radio 2 o completo y seis fondos. Los seis fondos salen de
/// los tokens: marca, critico, advertencia, exito, fondo suave y fondo suave 2.
library;

import 'package:flutter/material.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

enum AppBadgeTone { brand, critical, warning, success, neutral, info }

class AppBadge extends StatelessWidget {
  const AppBadge(
    this.label, {
    super.key,
    this.tone = AppBadgeTone.neutral,
    this.pill = false,
    this.icon,
  });

  final String label;
  final AppBadgeTone tone;
  final bool pill;
  final IconData? icon;

  Color get _background => switch (tone) {
        AppBadgeTone.brand => AppColors.brand,
        AppBadgeTone.critical => AppSemanticColors.criticalBg,
        AppBadgeTone.warning => AppSemanticColors.warningBg,
        AppBadgeTone.success => AppSemanticColors.successBg,
        AppBadgeTone.neutral => AppColors.backgroundSoft,
        AppBadgeTone.info => AppColors.backgroundSoft2,
      };

  Color get _foreground => switch (tone) {
        AppBadgeTone.brand => AppColors.surface,
        AppBadgeTone.critical => AppSemanticColors.criticalFg,
        AppBadgeTone.warning => AppSemanticColors.warningFg,
        AppBadgeTone.success => AppSemanticColors.successFg,
        AppBadgeTone.neutral => AppColors.textSecondary,
        AppBadgeTone.info => AppColors.inkBlue,
      };

  @override
  Widget build(BuildContext context) {
    final texto = AppTypography.micro.copyWith(
      color: _foreground,
      fontWeight: FontWeight.w600,
    );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(
          pill ? AppRadii.full : AppRadii.pill,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 11, color: _foreground),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(label, style: texto),
        ],
      ),
    );
  }
}
