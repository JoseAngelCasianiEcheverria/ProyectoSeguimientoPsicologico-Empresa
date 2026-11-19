/// Encabezado del contrato: alto variable, fondo traslucido y desenfoque.
///
/// El CSS de Figma pide `backdrop-filter: blur(12px)` en seis vistas. En
/// Flutter eso es `BackdropFilter` con `ImageFilter.blur`; el desenfoque es
/// caro en GPU, por eso `translucent` se puede apagar por pantalla.
library;

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    this.title,
    this.leading,
    this.actions,
    this.bottom,
    this.translucent = true,
    this.titleKey,
  });

  final String? title;
  final Widget? leading;
  final List<Widget>? actions;

  /// Contenido bajo la barra, por ejemplo una tira de fechas o un resumen.
  final Widget? bottom;
  final bool translucent;
  final Key? titleKey;

  @override
  Widget build(BuildContext context) {
    final barra = Container(
      decoration: BoxDecoration(
        color: translucent
            ? AppColors.surface.withValues(alpha: 0.95)
            : AppColors.surface,
        boxShadow: AppShadows.header,
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              height: 56,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                ),
                child: Row(
                  children: <Widget>[
                    ?leading,
                    if (leading != null) const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: title == null
                          ? const SizedBox.shrink()
                          : Text(
                              title!,
                              key: titleKey,
                              style: AppTypography.h3,
                              overflow: TextOverflow.ellipsis,
                            ),
                    ),
                    if (actions != null)
                      for (final action in actions!) action,
                  ],
                ),
              ),
            ),
            ?bottom,
          ],
        ),
      ),
    );

    if (!translucent) {
      return barra;
    }
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: barra,
      ),
    );
  }
}
