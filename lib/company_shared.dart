import 'dart:math' as math;

import 'package:flutter/material.dart';

// Widgets compartidos por las 4 pantallas de empresa.
// Antes cada pantalla tenía su propia copia privada de estos widgets.

// Paleta tomada del diseño de Figma (la misma de las pantallas de empresa).
const _muted = Color(0xFF5D6A72);
const _line = Color(0xFFD3D8D1);
const _soft = Color(0xFFEEF0EC);

// Tarjeta blanca con borde, base de cada sección.
class CompanyCard extends StatelessWidget {
  const CompanyCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: _line, width: 1.2),
      ),
      child: child,
    );
  }
}

// Etiqueta pequeña; puede llevar ícono o un puntito de estado. Si se le pasa
// un color distinto del gris, se resalta con ese color.
class CompanyTag extends StatelessWidget {
  const CompanyTag({
    required this.label,
    this.color = _muted,
    this.icon,
    this.dot = false,
    this.strong = false,
    super.key,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool dot;

  // Texto más grueso y con algo de espaciado (lo usa la matriz de permisos).
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final highlighted = color != _muted;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: strong ? 5 : 4),
      decoration: BoxDecoration(
        color: highlighted ? color.withValues(alpha: 0.08) : _soft,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: highlighted ? color.withValues(alpha: 0.45) : _line,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Icon(Icons.circle, size: 7, color: color),
            const SizedBox(width: 5),
          ],
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ],
          // Flexible: si no cabe, el texto se recorta con "..." en vez de
          // desbordarse.
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
                letterSpacing: strong ? 0.2 : 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Pinta un borde punteado alrededor del widget (CustomPaint).
class CompanyDashedBorderPainter extends CustomPainter {
  const CompanyDashedBorderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;
    const dashLength = 5.0;
    const gapLength = 4.0;

    // Lados horizontales (arriba y abajo).
    for (var x = 0.0; x < size.width; x += dashLength + gapLength) {
      final endX = math.min(x + dashLength, size.width);
      canvas
        ..drawLine(Offset(x, 0), Offset(endX, 0), paint)
        ..drawLine(Offset(x, size.height), Offset(endX, size.height), paint);
    }
    // Lados verticales (izquierda y derecha).
    for (var y = 0.0; y < size.height; y += dashLength + gapLength) {
      final endY = math.min(y + dashLength, size.height);
      canvas
        ..drawLine(Offset(0, y), Offset(0, endY), paint)
        ..drawLine(Offset(size.width, y), Offset(size.width, endY), paint);
    }
  }

  @override
  bool shouldRepaint(CompanyDashedBorderPainter oldDelegate) =>
      oldDelegate.color != color;
}
