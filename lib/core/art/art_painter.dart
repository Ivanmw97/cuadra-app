import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/contrast.dart';
import 'art_specs.dart';

Color _c(int hex, [double opacity = 1]) => Color(0xFF000000 | hex).withValues(alpha: opacity);

// Equivale a linear-gradient(<grados>, ...) de CSS: 180 va hacia abajo, 135 hacia la esquina inferior derecha.
ui.Shader _linear(Rect r, double deg, List<Color> colors, [List<double>? stops]) {
  final a = deg * pi / 180;
  final dx = sin(a);
  final dy = -cos(a);
  final len = (r.width * dx).abs() + (r.height * dy).abs();
  final center = r.center;
  return ui.Gradient.linear(
    Offset(center.dx - dx * len / 2, center.dy - dy * len / 2),
    Offset(center.dx + dx * len / 2, center.dy + dy * len / 2),
    colors,
    stops,
  );
}

void _fillLinear(Canvas canvas, Rect r, double deg, List<Color> colors, [List<double>? stops]) {
  canvas.drawRect(r, Paint()..shader = _linear(r, deg, colors, stops));
}

// radial-gradient(<rx>% <ry>% at <cx>% <cy>%, color, transparent <end>%): elipse que se desvanece hasta transparente.
void _radial(Canvas canvas, Rect r, double cx, double cy, double rx, double ry, Color color, double end) {
  final center = Offset(r.left + r.width * cx, r.top + r.height * cy);
  final radiusX = r.width * rx;
  final radiusY = r.height * ry;
  canvas.save();
  canvas.clipRect(r);
  canvas.translate(center.dx, center.dy);
  canvas.scale(1, radiusY / radiusX);
  canvas.drawCircle(
    Offset.zero,
    radiusX,
    Paint()..shader = ui.Gradient.radial(Offset.zero, radiusX, [color, color.withValues(alpha: 0)], [0, end]),
  );
  canvas.restore();
}

void _stripes(Canvas canvas, Rect r, double deg, double lineWidth, double period, Color color) {
  final a = deg * pi / 180;
  final d = Offset(sin(a), -cos(a));
  final p = Offset(cos(a), sin(a));
  final len = sqrt(r.width * r.width + r.height * r.height);
  final paint = Paint()
    ..color = color
    ..strokeWidth = lineWidth;
  canvas.save();
  canvas.clipRect(r);
  for (var t = -len / 2; t <= len / 2; t += period) {
    final pos = r.center + d * t;
    canvas.drawLine(pos - p * len, pos + p * len, paint);
  }
  canvas.restore();
}

// Lee el atributo `d` de un <path> de SVG (solo M, L, H, V, C, S, Z en mayúsculas, que es lo que usan las portadas de la web).
Path _svgPath(String d) {
  final tokens = RegExp(r'[MLHVCSZ]|-?\d+(?:\.\d+)?').allMatches(d).map((m) => m.group(0)!).toList();
  final path = Path();
  var i = 0;
  double next() => double.parse(tokens[i++]);
  var cmd = '';
  double x = 0, y = 0, cx2 = 0, cy2 = 0;
  var lastCubic = false;
  while (i < tokens.length) {
    if (RegExp(r'[A-Z]').hasMatch(tokens[i])) cmd = tokens[i++];
    switch (cmd) {
      case 'M':
        x = next();
        y = next();
        path.moveTo(x, y);
        lastCubic = false;
        cmd = 'L';
      case 'L':
        x = next();
        y = next();
        path.lineTo(x, y);
        lastCubic = false;
      case 'H':
        x = next();
        path.lineTo(x, y);
        lastCubic = false;
      case 'V':
        y = next();
        path.lineTo(x, y);
        lastCubic = false;
      case 'C':
        final x1 = next(), y1 = next();
        cx2 = next();
        cy2 = next();
        x = next();
        y = next();
        path.cubicTo(x1, y1, cx2, cy2, x, y);
        lastCubic = true;
      case 'S':
        final rx = lastCubic ? 2 * x - cx2 : x;
        final ry = lastCubic ? 2 * y - cy2 : y;
        cx2 = next();
        cy2 = next();
        x = next();
        y = next();
        path.cubicTo(rx, ry, cx2, cy2, x, y);
        lastCubic = true;
      case 'Z':
        path.close();
        lastCubic = false;
      default:
        i++;
    }
  }
  return path;
}

// <svg viewBox preserveAspectRatio="none"> pegado a una franja del contenedor.
void _svgFill(Canvas canvas, Rect area, double vbW, double vbH, List<(String, Color)> paths) {
  canvas.save();
  canvas.clipRect(area);
  canvas.translate(area.left, area.top);
  canvas.scale(area.width / vbW, area.height / vbH);
  for (final (d, color) in paths) {
    canvas.drawPath(_svgPath(d), Paint()..color = color);
  }
  canvas.restore();
}

// background-size: cover con viewBox fijo y centrado.
void _coverSvg(Canvas canvas, Size size, double vbW, double vbH, void Function(Canvas) draw) {
  final s = max(size.width / vbW, size.height / vbH);
  canvas.save();
  canvas.clipRect(Offset.zero & size);
  canvas.translate((size.width - vbW * s) / 2, (size.height - vbH * s) / 2);
  canvas.scale(s);
  draw(canvas);
  canvas.restore();
}

void _tile(Canvas canvas, Rect r, double w, double h, void Function(Canvas) draw) {
  canvas.save();
  canvas.clipRect(r);
  for (var y = r.top; y < r.bottom; y += h) {
    for (var x = r.left; x < r.right; x += w) {
      canvas.save();
      canvas.translate(x, y);
      draw(canvas);
      canvas.restore();
    }
  }
  canvas.restore();
}

class ArtPainter extends CustomPainter {
  const ArtPainter(this.set, this.id);

  final ArtSet set;
  final String id;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    switch (set) {
      case ArtSet.card:
        _card(canvas, size, r);
      case ArtSet.loan:
        _loan(canvas, size, r);
      case ArtSet.goal:
        _goal(canvas, size, r);
      case ArtSet.space:
        _space(canvas, size, r);
    }
  }

  void _card(Canvas canvas, Size size, Rect r) {
    switch (id) {
      case 'obsidiana':
        canvas.drawRect(r, Paint()..color = _c(0x090C0B));
        _coverSvg(canvas, size, 400, 250, (cv) {
          for (var n = 0; n < 9; n++) {
            final y = 20.0 + 28 * n;
            final green = n % 3 == 0;
            final p = Path()
              ..moveTo(-10, y)
              ..cubicTo(60, y - 30, 120, y + 40, 200, y + 5)
              ..cubicTo(280, y - 30, 340, y - 25, 410, y + 10);
            cv.drawPath(
              p,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.2
                ..color = green ? _c(0x059669, .55) : _c(0x1F2937, .9),
            );
          }
        });
      case 'jade':
        _fillLinear(canvas, r, 135, [_c(0x064E3B), _c(0x0F172A)]);
        _radial(canvas, r, .9, .9, .7, .7, _c(0x0F172A, .9), 1);
        _radial(canvas, r, .2, .2, .8, .6, _c(0x34D399, .55), .6);
      case 'lingote':
        _fillLinear(canvas, r, 135, [_c(0xD4AF37), _c(0xF3D77A), _c(0x78350F)], [0, .38, 1]);
        final white = Paint()..color = const Color(0x0FFFFFFF);
        final dark = Paint()..color = const Color(0x0D000000);
        for (var y = 0.0; y < size.height; y += 2) {
          canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), white);
          canvas.drawRect(Rect.fromLTWH(0, y + 1, size.width, 1), dark);
        }
      case 'carbono':
        canvas.drawRect(r, Paint()..color = _c(0x121516));
        final diamond = Path()
          ..moveTo(11, 0)
          ..lineTo(22, 11)
          ..lineTo(11, 22)
          ..lineTo(0, 11)
          ..close();
        _tile(
          canvas,
          r,
          22,
          22,
          (cv) => cv.drawPath(
            diamond,
            Paint()
              ..style = PaintingStyle.stroke
              ..color = _c(0x1E2426),
          ),
        );
        canvas.drawRect(Rect.fromLTWH(0, size.height * .76 - 1, size.width, 1), Paint()..color = _c(0x10B981));
      case 'abisales':
        _fillLinear(canvas, r, 135, [_c(0x0A1128), _c(0x1E293B)]);
        _coverSvg(canvas, size, 400, 250, (cv) {
          for (var k = 1; k <= 8; k++) {
            cv.drawCircle(
              const Offset(360, 230),
              40.0 * k,
              Paint()
                ..style = PaintingStyle.stroke
                ..color = _c(0x334155, .6),
            );
          }
        });
      case 'alabastro':
        _fillLinear(canvas, r, 135, [_c(0xF8FAFC), _c(0xECFDF5)]);
        _stripes(canvas, r, 45, 1, 7, _c(0xCBD5E1, .5));
      case 'borgona':
        _fillLinear(canvas, r, 135, [_c(0x2A0A18), _c(0x14090E)]);
        _radial(canvas, r, .8, .2, .7, .8, _c(0xBE185D, .6), .6);
      default:
        _fillLinear(canvas, r, 135, [_c(0x0B0F0E), _c(0x064E3B)]);
        _radial(canvas, r, .85, .1, 1.2, .9, _c(0x10B981, .55), .55);
    }
  }

  void _loan(Canvas canvas, Size size, Rect r) {
    switch (id) {
      case 'asfalto':
        final dark = _c(0x111827), yellow = _c(0xFACC15);
        _fillLinear(
          canvas,
          r,
          115,
          [dark, dark, yellow, yellow, dark, dark, yellow, yellow, dark, dark],
          [0, .72, .72, .76, .76, .82, .82, .84, .84, 1],
        );
      case 'horizonte':
        _fillLinear(canvas, r, 180, [_c(0x312E81), _c(0x9D174D), _c(0xF97316)], [0, .55, 1]);
      case 'cobalto':
        _fillLinear(canvas, r, 135, [_c(0x1D4ED8), _c(0x1E3A8A)]);
        final diag = sqrt(size.width * size.width + size.height * size.height);
        canvas.save();
        canvas.clipRect(r);
        canvas.drawCircle(Offset(size.width, 0), diag * .38, Paint()..color = const Color(0x1AFFFFFF));
        canvas.drawCircle(Offset(size.width, 0), diag * .22, Paint()..color = const Color(0x2EFFFFFF));
        canvas.restore();
      case 'arena':
        _fillLinear(canvas, r, 135, [_c(0xF5E9D0), _c(0xE7D3A8)]);
        final dot = Paint()..color = _c(0x785A28, .25);
        _tile(canvas, r, 14, 14, (cv) => cv.drawCircle(const Offset(.7, .7), 1.2, dot));
      case 'grafito':
        _fillLinear(canvas, r, 135, [_c(0x262B33), _c(0x14171C)]);
        _stripes(canvas, r, 135, 2, 10, const Color(0x0DFFFFFF));
      case 'coral':
        _fillLinear(canvas, r, 120, [_c(0xF43F5E), _c(0xC026D3)]);
        _radial(canvas, r, 1, 1, .6, 1.2, const Color(0x47FFFFFF), .6);
      case 'bosque':
        canvas.drawRect(r, Paint()..color = _c(0x14532D));
        final chevron = Path()
          ..moveTo(0, 11)
          ..lineTo(10, 1)
          ..lineTo(20, 11);
        _tile(
          canvas,
          r,
          20,
          12,
          (cv) => cv.drawPath(
            chevron,
            Paint()
              ..style = PaintingStyle.stroke
              ..color = const Color(0x1AFFFFFF),
          ),
        );
      default:
        _fillLinear(canvas, r, 120, [_c(0x0B1B3A), _c(0x16356B)]);
        final grid = Paint()..color = _c(0x7DAAFF, .18);
        for (var x = 0.0; x < size.width; x += 24) {
          canvas.drawRect(Rect.fromLTWH(x, 0, 1, size.height), grid);
        }
        for (var y = 0.0; y < size.height; y += 24) {
          canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), grid);
        }
    }
  }

  void _goal(Canvas canvas, Size size, Rect r) {
    Rect bottom(double f) => Rect.fromLTWH(0, size.height * (1 - f), size.width, size.height * f);
    switch (id) {
      case 'montanas':
        _fillLinear(canvas, r, 180, [_c(0xBAE6FD), _c(0xE0F2FE)]);
        _svgFill(canvas, bottom(.55), 400, 120, [
          ('M0 120V70L70 20 130 75 200 10 280 80 340 35 400 85V120Z', _c(0x0369A1, .55)),
          ('M0 120V95L60 60 120 100 190 55 260 105 330 70 400 100V120Z', _c(0x0C4A6E)),
        ]);
      case 'oceano':
        _fillLinear(canvas, r, 180, [_c(0x0EA5E9), _c(0x0C4A6E)]);
        _svgFill(canvas, bottom(.6), 400, 120, [
          ('M0 60C50 30 100 90 150 60S250 30 300 60 360 80 400 55V120H0Z', const Color(0x24FFFFFF)),
          ('M0 90C60 65 110 115 170 90S270 65 330 90 380 100 400 85V120H0Z', const Color(0x24FFFFFF)),
        ]);
      case 'confeti':
        canvas.drawRect(r, Paint()..color = _c(0xFFF7ED));
        _tile(canvas, r, 70, 70, (cv) {
          cv.drawCircle(const Offset(10, 12), 4, Paint()..color = _c(0xF97316));
          cv.drawCircle(const Offset(46, 20), 3, Paint()..color = _c(0x0EA5E9));
          cv.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(28, 44, 8, 8), const Radius.circular(2)), Paint()..color = _c(0xEC4899));
          cv.drawCircle(const Offset(60, 56), 4, Paint()..color = _c(0x22C55E));
          cv.save();
          cv.translate(9, 55);
          cv.rotate(25 * pi / 180);
          cv.drawRect(const Rect.fromLTWH(-3, -3, 6, 6), Paint()..color = _c(0xA855F7));
          cv.restore();
        });
      case 'aurora':
        canvas.drawRect(r, Paint()..color = _c(0x0B1020));
        _radial(canvas, r, .8, .2, .5, .7, _c(0xA78BFA, .7), .6);
        _radial(canvas, r, .2, .3, .6, .8, _c(0x34D399, .7), .6);
      case 'menta':
        _fillLinear(canvas, r, 135, [_c(0xA7F3D0), _c(0x5EEAD4), _c(0x67E8F9)], [0, .5, 1]);
      case 'lavanda':
        _fillLinear(canvas, r, 135, [_c(0xDDD6FE), _c(0xC4B5FD)]);
        _radial(canvas, r, .9, .9, .7, .9, _c(0xF472B6, .5), .6);
      case 'desierto':
        _fillLinear(canvas, r, 180, [_c(0xFED7AA), _c(0xFDBA74)]);
        _svgFill(canvas, bottom(.6), 400, 120, [
          ('M0 120V80C80 40 140 100 220 70S350 40 400 75V120Z', _c(0xEA580C, .35)),
          ('M0 120V100C90 75 150 115 240 95S360 80 400 100V120Z', _c(0xC2410C, .5)),
        ]);
      default:
        _fillLinear(canvas, r, 180, [_c(0x1E1B4B), _c(0xBE185D)], [0, .72]);
        final diag = sqrt(pow(size.width / 2, 2) + pow(size.height * 1.15, 2));
        final sun = Offset(size.width / 2, size.height * 1.15);
        canvas.save();
        canvas.clipRect(r);
        canvas.drawCircle(sun, diag * .28, Paint()..color = _c(0xFB923C));
        canvas.drawCircle(sun, diag * .16, Paint()..color = _c(0xFDE68A));
        canvas.restore();
    }
  }

  void _space(Canvas canvas, Size size, Rect r) {
    switch (id) {
      case 'tablero':
        final dark = Paint()..color = _c(0x0F172A);
        final light = Paint()..color = _c(0x1E293B);
        _tile(canvas, r, 36, 36, (cv) {
          cv.drawRect(const Rect.fromLTWH(18, 0, 18, 18), dark);
          cv.drawRect(const Rect.fromLTWH(18, 18, 18, 18), light);
          cv.drawRect(const Rect.fromLTWH(0, 18, 18, 18), dark);
          cv.drawRect(const Rect.fromLTWH(0, 0, 18, 18), light);
        });
      case 'burbujas':
        _fillLinear(canvas, r, 135, [_c(0x0891B2), _c(0x4F46E5)]);
        canvas.drawCircle(Offset(size.width * .9, size.height * .15), 10, Paint()..color = const Color(0x33FFFFFF));
        canvas.drawCircle(Offset(size.width * .75, size.height * .65), 26, Paint()..color = const Color(0x2EFFFFFF));
        canvas.drawCircle(Offset(size.width * .2, size.height * .3), 14, Paint()..color = const Color(0x40FFFFFF));
      case 'rayas':
        final a = Paint()..color = _c(0xFDE68A);
        final b = Paint()..color = _c(0xFCD34D);
        for (var x = 0.0, n = 0; x < size.width; x += 18, n++) {
          canvas.drawRect(Rect.fromLTWH(x, 0, 18, size.height), n.isEven ? a : b);
        }
      case 'prisma':
        canvas.drawRect(
          r,
          Paint()
            ..shader = ui.Gradient.sweep(
              Offset(size.width * .7, size.height * 1.2),
              [_c(0xEC4899), _c(0x8B5CF6), _c(0x3B82F6), _c(0xEC4899)],
              [0, 1 / 3, 2 / 3, 1],
              TileMode.clamp,
              0,
              2 * pi,
              Matrix4.rotationZ(120 * pi / 180).storage,
            ),
        );
      case 'noche':
        _fillLinear(canvas, r, 180, [_c(0x0B1026), _c(0x1E1B4B)]);
        _tile(canvas, r, 160, 110, (cv) {
          void star(double x, double y, double rad, double o) =>
              cv.drawCircle(Offset(x, y), rad, Paint()..color = Colors.white.withValues(alpha: o));
          star(14, 20, 1.2, 1);
          star(70, 12, 1, .7);
          star(118, 34, 1.6, 1);
          star(40, 70, 1, .6);
          star(96, 88, 1.3, .9);
          star(146, 80, 1, .7);
        });
      case 'ladrillo':
        canvas.drawRect(r, Paint()..color = _c(0xC2410C));
        final line = Paint()..color = const Color(0x33000000);
        for (var y = 0.0; y < size.height; y += 20) {
          canvas.drawRect(Rect.fromLTWH(0, y, size.width, 2), line);
        }
        for (var x = 0.0; x < size.width; x += 48) {
          canvas.drawRect(Rect.fromLTWH(x, 0, 2, size.height), line);
        }
      case 'selva':
        canvas.drawRect(r, Paint()..color = _c(0x052E16));
        final diag = sqrt(size.width * size.width + size.height * size.height);
        canvas.save();
        canvas.clipRect(r);
        canvas.drawCircle(Offset(size.width, 0), diag * .3, Paint()..color = _c(0x15803D));
        canvas.drawCircle(Offset(0, size.height), diag * .3, Paint()..color = _c(0x16A34A));
        canvas.restore();
      default:
        _fillLinear(canvas, r, 135, [_c(0x115E59), _c(0x134E4A)]);
        _tile(canvas, r, 44, 44, (cv) {
          RRect sq(double x, double y) => RRect.fromRectAndRadius(Rect.fromLTWH(x, y, 17, 17), const Radius.circular(4));
          cv.drawRRect(sq(3, 3), Paint()..color = const Color(0x1AFFFFFF));
          cv.drawRRect(sq(24, 24), Paint()..color = const Color(0x1AFFFFFF));
          cv.drawRRect(sq(24, 3), Paint()..color = const Color(0x0AFFFFFF));
        });
    }
  }

  @override
  bool shouldRepaint(ArtPainter old) => old.set != set || old.id != id;
}

class ArtSurface extends StatelessWidget {
  const ArtSurface({
    super.key,
    required this.set,
    required this.id,
    this.radius = 24,
    this.padding = EdgeInsets.zero,
    this.height,
    this.child,
  });

  final ArtSet set;
  final String? id;
  final double radius;
  final EdgeInsetsGeometry padding;
  final double? height;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final spec = artOf(set, id);
    final tone = artTone(spec);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      // Sin hijo la superficie mediría 0 de ancho en un contenedor suelto (el selector de portadas): ocupa el ancho que le den.
      child: LayoutBuilder(
        builder: (context, box) => ConstrainedBox(
          constraints: BoxConstraints(minWidth: box.hasBoundedWidth ? box.maxWidth : 0, minHeight: height ?? 0),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: tone.text),
            child: IconTheme.merge(
              data: IconThemeData(color: tone.text),
              child: CustomPaint(
                painter: ArtPainter(set, spec.id),
                foregroundPainter: spec.shine ? const _ShinePainter() : null,
                child: DecoratedBox(
                  // Velo mínimo para las portadas cuya luminosidad media no llega a 4,5:1 con ningún texto.
                  decoration: BoxDecoration(color: tone.scrimColor.withValues(alpha: tone.scrimAlpha)),
                  child: Padding(padding: padding, child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Texto de una portada: el definido en la web si se lee sobre su color medio (4,5:1); si no, el que sí se lea, con velo si hace falta.
Readable artTone(ArtSpec spec) {
  if (contrastRatio(spec.text, spec.base) >= minContrast) {
    return Readable(text: spec.text, secondary: spec.text, backgrounds: [spec.base]);
  }
  return readableOn([spec.base]);
}

// Brillo diagonal de las tarjetas con acabado brillante.
class _ShinePainter extends CustomPainter {
  const _ShinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final a = 115 * pi / 180;
    final dx = sin(a), dy = -cos(a);
    final len = (size.width * dx).abs() + (size.height * dy).abs();
    final c = r.center;
    canvas.drawRect(
      r,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(c.dx - dx * len / 2, c.dy - dy * len / 2),
          Offset(c.dx + dx * len / 2, c.dy + dy * len / 2),
          const [Color(0x00FFFFFF), Color(0x1FFFFFFF), Color(0x08FFFFFF), Color(0x00FFFFFF)],
          [.3, .48, .54, .7],
        ),
    );
  }

  @override
  bool shouldRepaint(_ShinePainter old) => false;
}
