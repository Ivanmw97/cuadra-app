import 'package:flutter/material.dart';

// Tiempos y curvas del lienzo v2 (hoja "Lenguaje y movimiento").
const riseCurve = Cubic(.2, .8, .2, 1);
const springCurve = Cubic(.34, 1.3, .64, 1);

const riseDuration = Duration(milliseconds: 500);
const riseStagger = Duration(milliseconds: 50);
const countDuration = Duration(milliseconds: 700);
const drawDuration = Duration(milliseconds: 600);
const pressDuration = Duration(milliseconds: 90);
const reducedDuration = Duration(milliseconds: 120);

// Con "reducir movimiento" activo solo queda un desvanecido corto.
bool motionOff(BuildContext context) => MediaQuery.disableAnimationsOf(context);

// Todo lo pulsable se encoge un 3 % al tocarlo. Escucha el puntero sin consumirlo, así que convive con InkWell y GestureDetector.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool value) {
    if (widget.enabled && _down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(scale: _down && !motionOff(context) ? 0.97 : 1, duration: pressDuration, child: widget.child),
    );
  }
}

// Entrada de un bloque: sube 14 px y aparece, con un desfase de 50 ms por posición.
class Rise extends StatefulWidget {
  const Rise({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<Rise> createState() => _RiseState();
}

class _RiseState extends State<Rise> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final off = motionOff(context);
    _controller.duration = off ? reducedDuration : riseDuration;
    if (off) {
      _controller.forward();
    } else {
      Future<void>.delayed(riseStagger * widget.index, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final off = motionOff(context);
    final curved = CurvedAnimation(parent: _controller, curve: off ? Curves.linear : riseCurve);
    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) => Opacity(
        opacity: curved.value.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, off ? 0 : 14 * (1 - curved.value)), child: child),
      ),
      child: widget.child,
    );
  }
}

// Los importes cuentan hasta su valor al entrar; los cambios posteriores también se animan desde el valor anterior.
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, required this.builder});

  final int value;
  final Widget Function(BuildContext context, int value) builder;

  @override
  Widget build(BuildContext context) {
    if (motionOff(context)) return builder(context, value);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: countDuration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => builder(context, v.round()),
    );
  }
}

// Gráficas, anillos y barras se dibujan de izquierda a derecha en 600 ms: `progress` va de 0 a 1.
class DrawIn extends StatelessWidget {
  const DrawIn({super.key, required this.builder, this.delay = Duration.zero});

  final Widget Function(BuildContext context, double progress) builder;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    if (motionOff(context)) return builder(context, 1);
    return _Delayed(
      delay: delay,
      builder: (go) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: go ? 1 : 0),
        duration: go ? drawDuration : Duration.zero,
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => builder(context, v),
      ),
    );
  }
}

class _Delayed extends StatefulWidget {
  const _Delayed({required this.delay, required this.builder});

  final Duration delay;
  final Widget Function(bool go) builder;

  @override
  State<_Delayed> createState() => _DelayedState();
}

class _DelayedState extends State<_Delayed> {
  bool _go = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.delay, () {
      if (mounted) setState(() => _go = true);
    });
  }

  @override
  Widget build(BuildContext context) => widget.builder(_go);
}

// Descubre el hijo de izquierda a derecha: así una gráfica ya pintada "se dibuja" sin tocar su painter.
class DrawClip extends StatelessWidget {
  const DrawClip({super.key, required this.progress, required this.child});

  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(clipper: _FractionClipper(progress), child: child);
}

class _FractionClipper extends CustomClipper<Rect> {
  _FractionClipper(this.fraction);

  final double fraction;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width * fraction, size.height);

  @override
  bool shouldReclip(_FractionClipper old) => old.fraction != fraction;
}
