/// Graficas del contrato.
///
/// Las series de color salen de `AppSemanticColors.chartPrimary` y
/// `chartSecondary`. La barra lleva radio `3px 3px 0 0`, que es
/// `AppRadii.chip` en el borde superior.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:mindjora_clinica/theme/tokens.dart';

class AppBarChart extends StatelessWidget {
  const AppBarChart({
    required this.values,
    super.key,
    this.labels,
    this.height = 120,
    this.barWidth = 18,
    this.colors = AppSemanticColors.chartPrimary,
  }) : assert(
          labels == null || labels.length == values.length,
          'Cada valor necesita su etiqueta.',
        );

  /// Valores entre 0 y 1.
  final List<double> values;
  final List<String>? labels;
  final double height;
  final double barWidth;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height + (labels == null ? 0 : 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          for (var index = 0; index < values.length; index++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: values[index].clamp(0.0, 1.0),
                          child: Container(
                            width: barWidth,
                            decoration: BoxDecoration(
                              color: colors[index % colors.length],
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(AppRadii.chip),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (labels != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.xs),
                      Text(labels![index], style: AppTypography.micro),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AppDonutChart extends StatelessWidget {
  const AppDonutChart({
    required this.values,
    super.key,
    this.size = 120,
    this.strokeWidth = 12,
    this.center,
    this.colors = AppSemanticColors.chartPrimary,
  });

  /// Valores sin normalizar: el pintor los reparte sobre el total.
  final List<double> values;
  final double size;
  final double strokeWidth;
  final Widget? center;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _DonutPainter(
          values: values,
          strokeWidth: strokeWidth,
          colors: colors,
        ),
        child: center == null ? null : Center(child: center),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.values,
    required this.strokeWidth,
    required this.colors,
  });

  final List<double> values;
  final double strokeWidth;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.shortestSide - strokeWidth) / 2,
    );
    final total = values.fold<double>(0, (suma, valor) => suma + valor);
    if (total <= 0) {
      canvas.drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..color = AppColors.backgroundSoft
          ..strokeWidth = strokeWidth
          ..style = PaintingStyle.stroke,
      );
      return;
    }

    var inicio = -math.pi / 2;
    for (var index = 0; index < values.length; index++) {
      final barrido = values[index] / total * math.pi * 2;
      canvas.drawArc(
        rect,
        inicio,
        barrido,
        false,
        Paint()
          ..color = colors[index % colors.length]
          ..strokeWidth = strokeWidth
          ..style = PaintingStyle.stroke,
      );
      inicio += barrido;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.colors != colors;
  }
}
