/// Estado de carga del contrato: indicador de marca y mensaje opcional.
library;

import 'package:flutter/material.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

class AppLoadingState extends StatelessWidget {
  const AppLoadingState({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.brand,
              ),
            ),
            if (message != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Text(message!, style: AppTypography.body, textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }
}
