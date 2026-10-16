/// Botones del sistema.
///
/// Los tres miden 48 de alto, con radio 4, según el contrato.
///
/// [PrimaryButton] y [SecondaryButton] envuelven un `FilledButton` y un
/// `OutlinedButton` reales. No se sustituyen: las pruebas de widget los buscan
/// por tipo (`find.widgetWithText(FilledButton, ...)`), y además el resto de la
/// app ya hereda el comportamiento accesible de esos widgets.
library;

import 'package:flutter/material.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.loading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final contenido = loading
        ? const SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.surface,
            ),
          )
        : Text(label);

    final boton = FilledButton(
      onPressed: loading ? null : onPressed,
      child: icon == null
          ? contenido
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 18),
                const SizedBox(width: AppSpacing.sm),
                contenido,
              ],
            ),
    );

    if (!expand) {
      return boton;
    }
    return SizedBox(width: double.infinity, child: boton);
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final boton = OutlinedButton(
      onPressed: onPressed,
      child: icon == null
          ? Text(label)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 18),
                const SizedBox(width: AppSpacing.sm),
                Text(label),
              ],
            ),
    );

    if (!expand) {
      return boton;
    }
    return SizedBox(width: double.infinity, child: boton);
  }
}

/// Acción que deshace algo o cierra el vínculo de un tercero.
///
/// Usa arcilla, no rojo: el rojo puro del sistema está reservado para `purge`.
class DestructiveButton extends StatelessWidget {
  const DestructiveButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.expand = true,
    this.strong = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final boton = SizedBox(
      height: AppComponentMetrics.buttonHeight,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: strong
              ? AppSemanticColors.destructiveStrong
              : AppSemanticColors.destructive,
          foregroundColor: AppColors.surface,
          textStyle: AppTypography.h4,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppRadii.standard)),
          ),
        ),
        child: icon == null
            ? Text(label)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(icon, size: 18),
                  const SizedBox(width: AppSpacing.sm),
                  Text(label),
                ],
              ),
      ),
    );

    if (!expand) {
      return boton;
    }
    return SizedBox(width: double.infinity, child: boton);
  }
}

/// Chip de filtro o etiqueta. Radio 3, fondo `backgroundSoft`; la variante
/// activa usa el verde de marca.
class AppChip extends StatelessWidget {
  const AppChip({
    required this.label,
    super.key,
    this.active = false,
    this.onTap,
    this.icon,
  });

  final String label;
  final bool active;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final chip = Chip(
      label: Text(label),
      avatar: icon == null ? null : Icon(icon, size: 14),
      backgroundColor: active ? AppColors.brand : AppColors.backgroundSoft,
      labelStyle: active
          ? AppTypography.caption.copyWith(color: AppColors.surface)
          : AppTypography.caption,
      side: BorderSide.none,
    );

    if (onTap == null) {
      return chip;
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.chip),
      child: chip,
    );
  }
}