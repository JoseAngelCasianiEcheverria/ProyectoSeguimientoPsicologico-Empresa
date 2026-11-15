/// Toast del contrato: aviso flotante de duracion corta y tres tonos.
library;

import 'package:flutter/material.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

enum AppToastTone { neutral, success, critical }

void showAppToast(
  BuildContext context,
  String message, {
  AppToastTone tone = AppToastTone.neutral,
}) {
  final background = switch (tone) {
    AppToastTone.neutral => AppColors.textStrong,
    AppToastTone.success => AppSemanticColors.successFg,
    AppToastTone.critical => AppSemanticColors.destructiveStrong,
  };

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: AppTypography.body.copyWith(color: AppColors.surface),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: background,
        duration: const Duration(seconds: 3),
      ),
    );
}
