import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// Mismo dibujo que BrandLogo.vue (cuadro con una diagonal), sobre una cuadrícula de 32.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 32, this.inverted = false});

  final double size;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return CustomPaint(
      size: Size.square(size),
      painter: _LogoPainter(
        background: inverted ? Colors.white : c.accent,
        stroke: inverted ? AppColors.brandDeep : c.onAccent,
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter({required this.background, required this.stroke});

  final Color background;
  final Color stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 32;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, 32 * k, 32 * k), Radius.circular(9 * k)), Paint()..color = background);
    final paint = Paint()
      ..color = stroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 * k
      ..strokeCap = StrokeCap.round;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(8 * k, 8 * k, 16 * k, 16 * k), Radius.circular(3 * k)), paint);
    canvas.drawLine(Offset(8 * k, 20 * k), Offset(20 * k, 8 * k), paint);
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.background != background || old.stroke != stroke;
}
