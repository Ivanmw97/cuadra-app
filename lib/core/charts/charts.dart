import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../format/money.dart';
import '../theme/app_colors.dart';
import '../ui/motion.dart';

void _paintText(Canvas canvas, String text, Offset anchor, TextStyle style, {TextAlign align = TextAlign.left}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final dx = switch (align) {
    TextAlign.right => anchor.dx - painter.width,
    TextAlign.center => anchor.dx - painter.width / 2,
    _ => anchor.dx,
  };
  painter.paint(canvas, Offset(dx, anchor.dy - painter.height / 2));
}

// Línea con área degradada; con ejes para la evolución del saldo y sin ellos para las minigráficas.
class SeriesChart extends StatelessWidget {
  const SeriesChart({super.key, required this.values, required this.color, this.height = 160, this.showAxes = false, this.strokeWidth});

  final List<double> values;
  final Color color;
  final double height;
  final bool showAxes;
  final double? strokeWidth;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _SeriesPainter(
          values: values,
          color: color,
          grid: c.line,
          label: c.muted,
          surface: c.surface,
          showAxes: showAxes,
          strokeWidth: strokeWidth ?? (showAxes ? 2.6 : 2),
        ),
      ),
    );
  }
}

class _SeriesPainter extends CustomPainter {
  _SeriesPainter({
    required this.values,
    required this.color,
    required this.grid,
    required this.label,
    required this.surface,
    required this.showAxes,
    required this.strokeWidth,
  });

  final List<double> values;
  final Color color;
  final Color grid;
  final Color label;
  final Color surface;
  final bool showAxes;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final left = showAxes ? 42.0 : 4.0;
    final bottom = showAxes ? 20.0 : 4.0;
    final chart = Rect.fromLTRB(left, 8, size.width - 8, size.height - bottom);

    var lo = values.reduce(math.min);
    var hi = values.reduce(math.max);
    if (hi - lo < 1) {
      hi = lo + 1;
    }
    final pad = (hi - lo) * 0.08;
    lo -= pad;
    hi += pad;

    double y(double v) => chart.bottom - (v - lo) / (hi - lo) * chart.height;
    double x(int i) => values.length == 1 ? chart.center.dx : chart.left + i / (values.length - 1) * chart.width;

    if (showAxes) {
      final style = TextStyle(fontSize: 11, color: label);
      for (var i = 0; i < 4; i++) {
        final value = lo + (hi - lo) * i / 3;
        final py = y(value);
        canvas.drawLine(
          Offset(chart.left, py),
          Offset(chart.right, py),
          Paint()
            ..color = grid
            ..strokeWidth = 1,
        );
        _paintText(canvas, formatCompact(value), Offset(chart.left - 6, py), style, align: TextAlign.right);
      }
      _paintText(canvas, '1', Offset(chart.left, size.height - 8), style);
      _paintText(canvas, '${values.length}', Offset(chart.right, size.height - 8), style, align: TextAlign.right);
    }

    final points = [for (var i = 0; i < values.length; i++) Offset(x(i), y(values[i]))];
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    if (points.length > 1) {
      const tension = 0.2;
      for (var i = 0; i < points.length - 1; i++) {
        final p0 = i > 0 ? points[i - 1] : points[i];
        final p1 = points[i];
        final p2 = points[i + 1];
        final p3 = i + 2 < points.length ? points[i + 2] : p2;
        final c1 = p1 + (p2 - p0) * tension;
        final c2 = p2 - (p3 - p1) * tension;
        line.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
      }

      final area = Path.from(line)
        ..lineTo(points.last.dx, chart.bottom)
        ..lineTo(points.first.dx, chart.bottom)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.18), color.withValues(alpha: 0)],
          ).createShader(chart),
      );
      canvas.drawPath(
        line,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final last = points.last;
    canvas.drawCircle(last, showAxes ? 7 : 4, Paint()..color = surface);
    canvas.drawCircle(last, showAxes ? 4.5 : 2.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SeriesPainter old) =>
      old.values != values || old.color != color || old.grid != grid || old.label != label || old.showAxes != showAxes;
}

class DonutSlice {
  const DonutSlice(this.value, this.color);

  final double value;
  final Color color;
}

class DonutChart extends StatelessWidget {
  const DonutChart({super.key, required this.slices, required this.centerValue, required this.centerLabel, this.size = 168});

  final List<DonutSlice> slices;
  final String centerValue;
  final String centerLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: Size.square(size), painter: _DonutPainter(slices, c.line)),
          Padding(
            padding: EdgeInsets.all(size * 0.2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(centerValue, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                Text(centerLabel, style: TextStyle(fontSize: 12, color: c.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.slices, this.track);

  final List<DonutSlice> slices;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 22.0;
    final rect = Offset.zero & size;
    final arc = rect.deflate(stroke / 2);
    final total = slices.fold<double>(0, (sum, s) => sum + s.value);
    canvas.drawArc(
      arc,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    if (total <= 0) return;

    final gap = slices.length > 1 ? 0.03 : 0.0;
    var start = -math.pi / 2;
    for (final slice in slices) {
      final sweep = slice.value / total * math.pi * 2;
      if (sweep <= gap) {
        start += sweep;
        continue;
      }
      canvas.drawArc(
        arc,
        start + gap / 2,
        sweep - gap,
        false,
        Paint()
          ..color = slice.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.slices != slices || old.track != track;
}

class BarGroup {
  const BarGroup({required this.label, required this.first, required this.second});

  final String label;
  final double first;
  final double second;
}

// Dos barras por mes (ingresos y gastos).
class GroupedBarsChart extends StatelessWidget {
  const GroupedBarsChart({super.key, required this.groups, required this.firstColor, required this.secondColor, this.height = 240});

  final List<BarGroup> groups;
  final Color firstColor;
  final Color secondColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _BarsPainter(groups, firstColor, secondColor, c.line, c.muted)),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter(this.groups, this.firstColor, this.secondColor, this.grid, this.label);

  final List<BarGroup> groups;
  final Color firstColor;
  final Color secondColor;
  final Color grid;
  final Color label;

  @override
  void paint(Canvas canvas, Size size) {
    if (groups.isEmpty) return;
    final chart = Rect.fromLTRB(42, 8, size.width - 4, size.height - 22);
    final style = TextStyle(fontSize: 11, color: label);

    var top = groups.fold<double>(0, (m, g) => math.max(m, math.max(g.first, g.second)));
    if (top <= 0) top = 1;

    for (var i = 0; i < 4; i++) {
      final value = top * i / 3;
      final py = chart.bottom - value / top * chart.height;
      canvas.drawLine(
        Offset(chart.left, py),
        Offset(chart.right, py),
        Paint()
          ..color = grid
          ..strokeWidth = 1,
      );
      _paintText(canvas, formatCompact(value), Offset(chart.left - 6, py), style, align: TextAlign.right);
    }

    final slot = chart.width / groups.length;
    final barWidth = math.min(slot * 0.26, 20.0);
    for (var i = 0; i < groups.length; i++) {
      final center = chart.left + slot * (i + 0.5);
      _bar(canvas, chart, top, center - barWidth - 1.5, barWidth, groups[i].first, firstColor);
      _bar(canvas, chart, top, center + 1.5, barWidth, groups[i].second, secondColor);
      _paintText(canvas, groups[i].label, Offset(center, size.height - 8), style, align: TextAlign.center);
    }
  }

  void _bar(Canvas canvas, Rect chart, double top, double left, double width, double value, Color color) {
    if (value <= 0) return;
    final h = value / top * chart.height;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(left, chart.bottom - h, width, h),
        topLeft: const Radius.circular(4),
        topRight: const Radius.circular(4),
      ),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_BarsPainter old) => old.groups != groups || old.firstColor != firstColor || old.grid != grid;
}

// Anillo de progreso que se dibuja en sentido horario; `child` va centrado dentro.
class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.percent, required this.color, this.size = 150, this.stroke = 14, this.child});

  final double percent;
  final Color color;
  final double size;
  final double stroke;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DrawIn(
      builder: (context, progress) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(fraction: (percent / 100).clamp(0.0, 1.0) * progress, color: color, track: c.line, stroke: stroke),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.fraction, required this.color, required this.track, required this.stroke});

  final double fraction;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arc = rect.deflate(stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arc, 0, math.pi * 2, false, base..color = track);
    if (fraction > 0) canvas.drawArc(arc, -math.pi / 2, math.pi * 2 * fraction, false, base..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.fraction != fraction || old.color != color || old.track != track || old.stroke != stroke;
}
