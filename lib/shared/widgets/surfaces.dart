/// Superficies y encabezados del sistema.
///
/// Fondo `AppColors.surface`, borde de 1 px sobre `AppColors.border` y radio 4.
/// Las alturas nunca son fijas: el export de Figma traía alturas de hasta 2100
/// dp, y en Flutter eso corresponde a `CustomScrollView`, no a un `SizedBox`.
library;

import 'package:flutter/material.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.color,
    this.borderColor,
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final contenido = Container(
      padding: padding,
      margin: margin,
      decoration: BoxDecoration(
        color: color ?? AppColors.surface,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadii.standard)),
        border: Border.all(color: borderColor ?? AppColors.border),
      ),
      child: child,
    );

    if (onTap == null) {
      return contenido;
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.standard),
      child: contenido,
    );
  }
}

/// Encabezado de sección: overline para la categoría y `h3` para el título.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    super.key,
    this.overline,
    this.trailing,
    this.subtitle,
  });

  final String title;
  final String? overline;
  final Widget? trailing;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.lg,
        bottom: AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (overline != null) ...<Widget>[
                  Text(overline!.toUpperCase(), style: AppTypography.overline),
                  const SizedBox(height: AppSpacing.xxs),
                ],
                Text(title, style: AppTypography.h3),
                if (subtitle != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(subtitle!, style: AppTypography.caption),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Separador del sistema. 1 px sobre `AppColors.border`.
class AppDivider extends StatelessWidget {
  const AppDivider({super.key, this.indent = 0, this.height});

  final double indent;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: indent),
      child: Divider(height: height, color: AppColors.border),
    );
  }
}

/// Estado vacío del sistema. Aparece en la agenda sin citas, en el directorio
/// sin pacientes y en el historial sin registros.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    required this.message,
    super.key,
    this.icon,
    this.action,
  });

  final String title;
  final String message;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 32, color: AppColors.textPlaceholder),
              const SizedBox(height: AppSpacing.md),
            ],
            Text(title, style: AppTypography.h4, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              style: AppTypography.body,
              textAlign: TextAlign.center,
            ),
            if (action != null) ...<Widget>[
              const SizedBox(height: AppSpacing.lg),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Barra de progreso del sistema: alto 8, pista `backgroundSoft`, relleno de
/// marca y radio completo.
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({required this.value, super.key, this.color});

  /// Progreso entre 0 y 1.
  final double value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final seguro = value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.full),
      child: LinearProgressIndicator(
        value: seguro,
        minHeight: AppComponentMetrics.progressHeight,
        backgroundColor: AppColors.backgroundSoft,
        color: color ?? AppColors.brand,
      ),
    );
  }
}