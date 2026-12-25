import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/motion.dart';

const _mint = Color(0xFF9FE3C8);
const _panelCurve = Cubic(.7, 0, .2, 1);
const _letterCurve = Cubic(.2, .8, .2, 1);
const _popCurve = Cubic(.34, 1.4, .64, 1);

const introLength = Duration(milliseconds: 4100);

// Instante (en segundos) en que cada bloque del formulario empieza a subir.
const formStartSeconds = 3.0;

double _seg(double t, double start, double length, [Curve curve = Curves.linear]) =>
    curve.transform(((t - start) / length).clamp(0.0, 1.0));

// Cabecera verde del acceso. Con `playing` repite la secuencia completa (panel a pantalla completa que se encoge hasta la cabecera);
// sin ella se muestra directamente el estado final.
class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, required this.animation, required this.height, this.tagline = 'Tus cuentas, claras.'});

  final Animation<double> animation;
  final double height;
  final String tagline;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final media = MediaQuery.of(context);
    final size = media.size;
    final double top = 62.0 + math.max<double>(0, media.padding.top - 24);
    final reduced = motionOff(context);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = reduced ? introLength.inMilliseconds / 1000 : animation.value * introLength.inMilliseconds / 1000;
        final shrink = _seg(t, 1.9, 1.1, _panelCurve);
        final panelHeight = ui.lerpDouble(size.height, height, shrink)!;
        final radius = 44 * shrink;
        final center = Offset(size.width / 2, size.height * 0.355);
        // El logo empieza centrado y 1,6 veces más grande, y viaja a su sitio con el panel.
        final from = Offset(center.dx - (28 + 88), center.dy - (top + 22));
        final move = Offset.lerp(from, Offset.zero, shrink)!;
        final scale = ui.lerpDouble(1.6, 1, shrink)!;

        return Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: panelHeight,
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(radius)),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: const Alignment(-0.6, -1),
                      end: const Alignment(0.6, 1),
                      colors: c.heroGradient,
                      stops: const [0, 0.55, 1],
                    ),
                  ),
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      Positioned(
                        right: -60,
                        top: -60,
                        child: Container(
                          width: 220,
                          height: 220,
                          decoration: const BoxDecoration(color: Color(0x12FFFFFF), shape: BoxShape.circle),
                        ),
                      ),
                      if (!reduced) ...[
                        for (final delay in const [0.7, 1.1, 1.5]) _Ring(t: t, delay: delay, left: size.width / 2 - 60),
                        for (final coin in _coins) _Coin(t: t, coin: coin),
                      ],
                      Positioned(
                        left: 0,
                        top: 150,
                        width: size.width,
                        height: 120,
                        child: CustomPaint(painter: _CurvePainter(_seg(t, 2.7, 1.1, const Cubic(.4, 0, .2, 1)))),
                      ),
                      Positioned(
                        left: 28,
                        top: 250,
                        child: Opacity(
                          opacity: _seg(t, 3.0, 0.6),
                          child: Transform.translate(
                            offset: Offset(0, 8 * (1 - _seg(t, 3.0, 0.6))),
                            child: Text(tagline, style: TextStyle(color: c.onHero, fontSize: 15)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 28,
              top: top,
              width: 176,
              height: 44,
              child: Transform.translate(
                offset: move,
                child: Transform.scale(
                  scale: scale,
                  child: FittedBox(
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.scaleDown,
                    child: _Lockup(t: t, color: c.onHero),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Lockup extends StatelessWidget {
  const _Lockup({required this.t, required this.color});

  final double t;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const word = 'Cuadra';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 44, height: 44, child: CustomPaint(painter: _QuadsPainter(t))),
        const SizedBox(width: 14),
        for (var i = 0; i < word.length; i++)
          Opacity(
            opacity: _seg(t, 0.6 + 0.08 * i, 0.55, _letterCurve),
            child: Transform.translate(
              offset: Offset(0, 22 * (1 - _seg(t, 0.6 + 0.08 * i, 0.55, _letterCurve))),
              child: Text(
                word[i],
                style: displayStyle(34, weight: FontWeight.w600, color: color, height: 44 / 34).copyWith(letterSpacing: -0.8),
              ),
            ),
          ),
      ],
    );
  }
}

// Cuadrado de 2×2 piezas redondeadas que aparecen una a una con rebote.
class _QuadsPainter extends CustomPainter {
  _QuadsPainter(this.t);

  final double t;

  static const _pieces = [
    (Offset(0, 0), Colors.white, 1.0, 0.1),
    (Offset(25, 0), _mint, 1.0, 0.22),
    (Offset(0, 25), _mint, 0.6, 0.34),
    (Offset(25, 25), Colors.white, 1.0, 0.46),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (origin, color, opacity, delay) in _pieces) {
      final p = _seg(t, delay, 0.6, _popCurve);
      if (p <= 0) continue;
      canvas.save();
      canvas.translate(origin.dx + 9.5, origin.dy + 9.5);
      canvas.rotate(-20 * math.pi / 180 * (1 - p));
      canvas.scale(math.max(p, 0));
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-9.5, -9.5, 19, 19), const Radius.circular(6)),
        Paint()..color = color.withValues(alpha: opacity * math.min(1, p * 1.4)),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_QuadsPainter old) => old.t != t;
}

class _Ring extends StatelessWidget {
  const _Ring({required this.t, required this.delay, required this.left});

  final double t;
  final double delay;
  final double left;

  @override
  Widget build(BuildContext context) {
    final p = _seg(t, delay, 1.5, Curves.easeOut);
    if (p <= 0 || p >= 1) return const SizedBox.shrink();
    return Positioned(
      left: left,
      top: 240,
      child: Opacity(
        opacity: 0.5 * (1 - p),
        child: Transform.scale(
          scale: ui.lerpDouble(0.3, 3.4, p)!,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _mint, width: 2),
            ),
          ),
        ),
      ),
    );
  }
}

class _CoinSpec {
  const _CoinSpec(this.left, this.top, this.size, this.delay);

  final double left;
  final double top;
  final double size;
  final double delay;
}

const _coins = [
  _CoinSpec(48, 560, 14, 0.3),
  _CoinSpec(320, 600, 18, 0.7),
  _CoinSpec(110, 680, 10, 1.0),
  _CoinSpec(270, 520, 12, 1.2),
  _CoinSpec(200, 640, 16, 1.4),
];

// Monedas difusas que flotan hacia arriba por detrás del logo.
class _Coin extends StatelessWidget {
  const _Coin({required this.t, required this.coin});

  final double t;
  final _CoinSpec coin;

  @override
  Widget build(BuildContext context) {
    final p = _seg(t, coin.delay, 2.2, Curves.easeInOut);
    if (p <= 0 || p >= 1) return const SizedBox.shrink();
    final opacity = p < 0.3 ? 0.5 * p / 0.3 : 0.5 * (1 - (p - 0.3) / 0.7);
    return Positioned(
      left: coin.left,
      top: coin.top + ui.lerpDouble(40, -120, p)!,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Container(
          width: coin.size,
          height: coin.size,
          decoration: const BoxDecoration(color: Color(0x59FFFFFF), shape: BoxShape.circle),
        ),
      ),
    );
  }
}

// La curva se dibuja de izquierda a derecha sobre el trazado del lienzo (390×120).
class _CurvePainter extends CustomPainter {
  _CurvePainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final path = Path()
      ..moveTo(20, 90)
      ..cubicTo(70, 70, 90, 100, 140, 70)
      ..cubicTo(190, 40, 220, 40, 260, 56)
      ..cubicTo(300, 72, 340, 20, 372, 10);
    final metric = path.computeMetrics().first;
    canvas.scale(size.width / 390, size.height / 120);
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = _mint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_CurvePainter old) => old.progress != progress;
}
