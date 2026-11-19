/// Modal del contrato: superficie, radio 4 y acciones al pie.
library;

import 'package:flutter/material.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

/// Abre un modal del sistema y devuelve lo que devuelva su `Navigator.pop`.
Future<T?> showAppModal<T>({
  required BuildContext context,
  required Widget child,
  String? title,
  List<Widget> actions = const <Widget>[],
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: AppColors.textStrong.withValues(alpha: 0.4),
    builder: (_) => AppModal(title: title, actions: actions, child: child),
  );
}

class AppModal extends StatelessWidget {
  const AppModal({
    required this.child,
    super.key,
    this.title,
    this.actions = const <Widget>[],
  });

  final Widget child;
  final String? title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadii.standard)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (title != null) ...<Widget>[
                Text(title!, style: AppTypography.h3),
                const SizedBox(height: AppSpacing.md),
              ],
              Flexible(child: child),
              if (actions.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: actions,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
