import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/nav_metrics.dart';
import '../../providers/providers.dart';
import 'auth_intro_policy.dart';
import 'auth_layout.dart';

// Pantalla de carga nativa, medida sobre assets/brand/splash_logo_512.png: lienzo de 128 dp (512 px) centrado, con cuatro cuadrados de 93 px,
// separados 28 px y de radio ~29 px. Los cuadrados se pintan en vez de cargar la imagen para que el primer fotograma de Flutter no espere a decodificarla.
const splashGreen = Color(0xFF0B4A37);
const splashCanvas = 128.0;
const _splashSide = 93 / 512 * splashCanvas;
const _splashGap = 28 / 512 * splashCanvas;
const _splashRadius = 29 / 512 * splashCanvas;
const splashLogoSize = 2 * _splashSide + _splashGap;

// Línea de tiempo de la intro, en milisegundos de un único controlador.
const introMillis = 1400;
const _holdEnd = 200;
const _travelEnd = 800;
const _wordStart = 700;
const _wordEnd = 900;

const _markSize = 34.0;
const _finalSide = _markSize * 19 / 44;
const _finalGap = _markSize - 2 * _finalSide;

// Fondo verde y logo centrados: lo mismo que pinta el sistema antes de que arranque Flutter.
class SplashFrame extends StatelessWidget {
  const SplashFrame({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: splashGreen,
      child: Center(
        child: SizedBox.square(
          dimension: splashLogoSize,
          child: CustomPaint(painter: _LogoPainter(0, light: false)),
        ),
      ),
    );
  }
}

// Logo de cuatro cuadrados que pasa del aspecto de la pantalla de carga (`e` = 0) al del lockup de Acceso (`e` = 1), colores incluidos.
class _LogoPainter extends CustomPainter {
  const _LogoPainter(this.e, {this.colorProgress, this.light = false, this.finalColors});

  final double e;
  final double? colorProgress;
  final bool light;
  final List<Color>? finalColors;

  static const _mint = Color(0xFF9FE3C8);
  static const _start = [Color(0xFFFFFFFF), _mint, Color(0x969FE3C8), Color(0xFFFFFFFF)];

  @override
  void paint(Canvas canvas, Size size) {
    final side = _lerp(_splashSide, _finalSide, e);
    final gap = _lerp(_splashGap, _finalGap, e);
    final radius = _lerp(_splashRadius, side * .32, e);
    final end = finalColors ?? _start;
    final k = colorProgress ?? e;
    final total = 2 * side + gap;
    final origin = Offset((size.width - total) / 2, (size.height - total) / 2);
    for (var i = 0; i < 4; i++) {
      final left = origin.dx + (i.isEven ? 0 : side + gap);
      final top = origin.dy + (i < 2 ? 0 : side + gap);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(left, top, side, side), Radius.circular(radius)),
        Paint()..color = Color.lerp(_start[i], end[i], k)!,
      );
    }
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  bool shouldRepaint(_LogoPainter old) => old.e != e || old.colorProgress != colorProgress || old.finalColors != finalColors;
}

class _DiscPainter extends CustomPainter {
  const _DiscPainter(this.center, this.radius);

  final Offset center;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(center, radius, Paint()..color = splashGreen);
  }

  @override
  bool shouldRepaint(_DiscPainter old) => old.center != center || old.radius != radius;
}

enum _Stage { holding, playing, fading, done }

// Lo que Acceso necesita saber de la intro. `form` y `backdrop` van de 0 a 1; con la intro terminada valen 1.
class AuthIntroScope extends InheritedWidget {
  const AuthIntroScope({
    super.key,
    required this.form,
    required this.backdrop,
    required this.markHidden,
    required this.lockup,
    required this.managed,
    required this.attach,
    required this.detach,
    required super.child,
  });

  final Animation<double> form;
  final Animation<double> backdrop;
  // El logo de Acceso se oculta mientras el de la intro viaja hacia su sitio.
  final bool markHidden;
  // Esquina superior izquierda del logo de Acceso en pantalla, que Acceso publica una vez medido su diseño.
  final ValueNotifier<Offset?> lockup;
  // La intro gobierna la entrada de Acceso; si no, Acceso lleva la suya.
  final bool managed;
  final VoidCallback attach;
  final VoidCallback detach;

  static AuthIntroScope? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AuthIntroScope>();

  @override
  bool updateShouldNotify(AuthIntroScope old) =>
      markHidden != old.markHidden || managed != old.managed || form != old.form || backdrop != old.backdrop;
}

// Capa sobre toda la app: sostiene la pantalla de carga hasta resolver la sesión y, sin sesión, la convierte en Acceso moviendo el logo hasta su sitio.
// Vive encima del navegador, así que el logo cruza de la carga a Acceso sin cambiar de ruta.
class AuthIntroLayer extends ConsumerStatefulWidget {
  const AuthIntroLayer({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AuthIntroLayer> createState() => _AuthIntroLayerState();
}

class _AuthIntroLayerState extends ConsumerState<AuthIntroLayer> with TickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: introMillis),
  );
  late final AnimationController _fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 180));
  late final Animation<double> _form = _run.drive(CurveTween(curve: const Interval(_travelEnd / introMillis, 1)));
  late final Animation<double> _backdrop = _run.drive(
    CurveTween(curve: const Interval(_holdEnd / introMillis, _travelEnd / introMillis, curve: Curves.easeInOutCubic)),
  );
  _Stage _stage = _Stage.holding;
  final _lockup = ValueNotifier<Offset?>(null);
  int _attached = 0;

  @override
  void initState() {
    super.initState();
    _run.addStatusListener((status) {
      if (status == AnimationStatus.completed && _stage == _Stage.playing) setState(() => _stage = _Stage.done);
    });
    _fade.addStatusListener((status) {
      if (status == AnimationStatus.completed && _stage == _Stage.fading) setState(() => _stage = _Stage.done);
    });
    AuthIntroPolicy.epoch.addListener(_replay);
  }

  bool _listening = false;

  // Se engancha aquí y no en initState porque resolver la sesión consulta si el movimiento está reducido, que necesita el contexto.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_listening) return;
    _listening = true;
    ref.listenManual(authStateProvider, (_, next) => _resolve(next), fireImmediately: true);
  }

  @override
  void dispose() {
    AuthIntroPolicy.epoch.removeListener(_replay);
    _run.dispose();
    _fade.dispose();
    _lockup.dispose();
    super.dispose();
  }

  void _resolve(AsyncValue<Object?> auth) {
    if (_stage != _Stage.holding) return;
    if (!auth.hasValue) {
      // Mientras se resuelve la sesión solo corre el tramo en que el logo no se mueve.
      if (!_run.isAnimating && _run.value == 0) {
        _run.animateTo(
          _holdEnd / introMillis,
          duration: const Duration(milliseconds: _holdEnd),
          curve: Curves.linear,
        );
      }
      return;
    }
    if (auth.value != null) {
      _fadeOut();
    } else if (AuthIntroPolicy.suppressed) {
      _finish();
    } else if (_reduced) {
      _fadeOut(const Duration(milliseconds: 150));
    } else {
      setState(() => _stage = _Stage.playing);
      _run.forward();
    }
  }

  bool get _reduced => MediaQuery.disableAnimationsOf(context);

  void _finish() {
    _run.value = 1;
    setState(() => _stage = _Stage.done);
  }

  void _fadeOut([Duration duration = const Duration(milliseconds: 180)]) {
    // Con sesión no hay Acceso debajo; sin ella (movimiento reducido) Acceso se muestra ya en su estado final.
    _run.value = 1;
    _fade.duration = duration;
    setState(() => _stage = _Stage.fading);
    _fade.forward(from: 0);
  }

  void _skip() {
    if (_stage == _Stage.playing) {
      _finish();
    }
  }

  // La app vuelve a primer plano sin sesión: si Acceso está a la vista la intro se rehace entera desde el fotograma 0.
  void _replay() {
    if (!mounted || _attached == 0) return;
    if (AuthIntroPolicy.suppressed) {
      _finish();
    } else if (_reduced) {
      _run.value = 1;
      _fade.duration = const Duration(milliseconds: 150);
      setState(() => _stage = _Stage.fading);
      _fade.forward(from: 0);
    } else {
      _fade.value = 0;
      _run.value = 0;
      setState(() => _stage = _Stage.playing);
      _run.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final hidden = _stage == _Stage.holding || _stage == _Stage.playing;
    return AuthIntroScope(
      form: _form,
      backdrop: _backdrop,
      markHidden: hidden,
      lockup: _lockup,
      managed: true,
      attach: () => _attached++,
      detach: () => _attached--,
      child: Stack(
        textDirection: TextDirection.ltr,
        children: [
          Positioned.fill(child: widget.child),
          if (_stage != _Stage.done) Positioned.fill(child: _overlay(context)),
        ],
      ),
    );
  }

  Widget _overlay(BuildContext context) {
    if (_stage == _Stage.fading) {
      return IgnorePointer(
        child: AnimatedBuilder(
          animation: _fade,
          builder: (context, child) => Opacity(opacity: 1 - _fade.value, child: child),
          child: const SplashFrame(),
        ),
      );
    }
    final size = MediaQuery.sizeOf(context);
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final screenCenter = Offset(size.width / 2, size.height / 2);
    // Radio que cubre la pantalla entera desde su centro (más 2 dp para que no quede ningún píxel de borde sin cubrir).
    final coverRadius = math.sqrt(screenCenter.dx * screenCenter.dx + screenCenter.dy * screenCenter.dy) + 2;
    final finalColors = dark
        ? [c.accent, const Color(0xFF9FE3C8), const Color(0xFF6FD6AE), c.accent]
        : [const Color(0xFF0F6B4F), const Color(0xFF3DBE92), const Color(0xFF9FE3C8), const Color(0xFF0F6B4F)];
    final word = Text(
      'Cuadra',
      style: displayStyle(22, weight: FontWeight.w600, color: c.ink).copyWith(letterSpacing: -0.5),
    );

    return AuthTextScale(
      child: Material(
        type: MaterialType.transparency,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _skip,
          child: AnimatedBuilder(
            animation: Listenable.merge([_run, _lockup]),
            builder: (context, _) {
              final lockup = _lockup.value ?? Offset(pageMargin(context), MediaQuery.paddingOf(context).top + 16);
              final target = lockup + const Offset(_markSize / 2, _markSize / 2);
              final ms = _run.value * introMillis;
              final e = Curves.easeInOutCubic.transform(((ms - _holdEnd) / (_travelEnd - _holdEnd)).clamp(0.0, 1.0));
              final center = Offset.lerp(screenCenter, target, e)!;
              final colorProgress = Curves.easeInOutCubic.transform(((e - .35) / .65).clamp(0.0, 1.0));
              final wordT = Curves.easeOutCubic.transform(((ms - _wordStart) / (_wordEnd - _wordStart)).clamp(0.0, 1.0));
              return Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _DiscPainter(center, coverRadius * (1 - e)))),
                  Positioned(
                    left: center.dx - splashCanvas / 2,
                    top: center.dy - splashCanvas / 2,
                    width: splashCanvas,
                    height: splashCanvas,
                    child: CustomPaint(
                      painter: _LogoPainter(e, colorProgress: colorProgress, finalColors: finalColors),
                    ),
                  ),
                  Positioned(
                    left: lockup.dx + _markSize + _markSize * .26,
                    top: lockup.dy,
                    height: _markSize,
                    child: Center(
                      child: Opacity(
                        opacity: wordT,
                        child: Transform.translate(offset: Offset(-8 * (1 - wordT), 0), child: word),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
