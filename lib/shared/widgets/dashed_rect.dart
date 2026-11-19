import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Marco rectangular punteado de los avisos legales del login y el registro.
class DashedRectPainter extends CustomPainter {
  const DashedRectPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    const dashLength = 5.0;
    const gapLength = 4.0;

    for (var x = 0.0; x < size.width; x += dashLength + gapLength) {
      final endX = math.min(x + dashLength, size.width);
      canvas
        ..drawLine(Offset(x, 0), Offset(endX, 0), paint)
        ..drawLine(Offset(x, size.height), Offset(endX, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += dashLength + gapLength) {
      final endY = math.min(y + dashLength, size.height);
      canvas
        ..drawLine(Offset(0, y), Offset(0, endY), paint)
        ..drawLine(Offset(size.width, y), Offset(size.width, endY), paint);
    }
  }

  @override
  bool shouldRepaint(DashedRectPainter oldDelegate) =>
      oldDelegate.color != color;
}
