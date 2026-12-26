import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/motion.dart';
import 'auth_widgets.dart';

// Círculo suave del fondo, asomando por la esquina superior derecha. No lleva semántica ni recibe toques.
class AuthBackdrop extends StatelessWidget {
  const AuthBackdrop({super.key, this.size = 260, this.offset = -70, this.reveal});

  final double size;
  // Cuánto asoma fuera de la pantalla (negativo) por arriba y por la derecha.
  final double offset;
  // Entrada del círculo junto con la intro: aparece creciendo desde el 80 %.
  final Animation<double>? reveal;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final circle = DecoratedBox(
      decoration: BoxDecoration(color: c.accentSoft.withValues(alpha: .7), shape: BoxShape.circle),
      child: SizedBox.square(dimension: size),
    );
    return Positioned.fill(
      child: ExcludeSemantics(
        child: IgnorePointer(
          child: Stack(
            children: [
              Positioned(
                right: offset,
                top: offset,
                child: reveal == null
                    ? circle
                    : AnimatedBuilder(
                        animation: reveal!,
                        builder: (context, child) => Opacity(
                          opacity: reveal!.value,
                          child: Transform.scale(scale: 0.8 + 0.2 * reveal!.value, child: child),
                        ),
                        child: circle,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Marca de cuatro cuadrados 2×2 con la palabra «Cuadra». Con `entrance` los cuadrados hacen «pop» escalonados.
class CuadraMark extends StatelessWidget {
  const CuadraMark({super.key, this.size = 34, this.wordSize = 22, this.entrance, this.entranceMillis = 0});

  final double size;
  final double wordSize;
  final Animation<double>? entrance;
  // Duración total de `entrance`, para convertir su valor en milisegundos.
  final int entranceMillis;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = dark
        ? [c.accent, const Color(0xFF9FE3C8), const Color(0xFF6FD6AE), c.accent]
        : [const Color(0xFF0F6B4F), const Color(0xFF3DBE92), const Color(0xFF9FE3C8), const Color(0xFF0F6B4F)];
    final side = size * 19 / 44;
    final gap = size - 2 * side;
    final animation = entrance ?? const AlwaysStoppedAnimation<double>(1);
    return Semantics(
      label: 'Cuadra',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: size,
            child: AnimatedBuilder(
              animation: animation,
              builder: (context, _) {
                final ms = entrance == null ? 1e9 : animation.value * entranceMillis;
                Widget square(int i) {
                  final t = ((ms - i * 100) / 450).clamp(0.0, 1.0);
                  final scale = 0.6 + 0.4 * springCurve.transform(t);
                  return Positioned(
                    left: i.isEven ? 0 : side + gap,
                    top: i < 2 ? 0 : side + gap,
                    child: Opacity(
                      opacity: math.min(1.0, t * 3),
                      child: Transform.scale(
                        scale: scale,
                        child: Container(
                          width: side,
                          height: side,
                          decoration: BoxDecoration(color: colors[i], borderRadius: BorderRadius.circular(side * .32)),
                        ),
                      ),
                    ),
                  );
                }

                return Stack(children: [for (var i = 0; i < 4; i++) square(i)]);
              },
            ),
          ),
          SizedBox(width: size * 0.26),
          Text(
            'Cuadra',
            style: displayStyle(wordSize, weight: FontWeight.w600, color: c.ink).copyWith(letterSpacing: -0.5),
          ),
        ],
      ),
    );
  }
}

// Las tarjetas flotan salvo que se desactive: las pruebas lo fijan para poder comparar fotogramas y para que la pantalla se asiente.
final authFloatingProvider = Provider<bool>((ref) => true);

// Las dos tarjetas decorativas de la esquina: entran con el resto y después flotan en bucle suave. El bucle se detiene con la app en segundo plano.
class AuthFloatingCards extends ConsumerStatefulWidget {
  const AuthFloatingCards({super.key, required this.entrance, required this.entranceMillis, required this.index});

  final Animation<double> entrance;
  final int entranceMillis;
  final int index;

  @override
  ConsumerState<AuthFloatingCards> createState() => _AuthFloatingCardsState();
}

class _AuthFloatingCardsState extends ConsumerState<AuthFloatingCards> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _period = 5.0;

  late final Ticker _ticker = createTicker((elapsed) => _cycles.value = _base + elapsed.inMicroseconds / (_period * 1e6));
  final _cycles = ValueNotifier<double>(0);
  double _base = 0;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.entrance.addListener(_sync);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(AuthFloatingCards old) {
    super.didUpdateWidget(old);
    if (old.entrance != widget.entrance) {
      old.entrance.removeListener(_sync);
      widget.entrance.addListener(_sync);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  void _sync() {
    final entered = widget.entrance.value >= 1;
    if (!entered) {
      if (_ticker.isActive) _ticker.stop();
      _base = 0;
      _cycles.value = 0;
      return;
    }
    final run = _foreground && !motionOff(context) && ref.read(authFloatingProvider);
    if (run && !_ticker.isActive) {
      _ticker.start();
    } else if (!run && _ticker.isActive) {
      _base = _cycles.value;
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.entrance.removeListener(_sync);
    _ticker.dispose();
    _cycles.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.sizeOf(context).width < 350 ? 0.8 : 1.0;
    Widget card({required double angle, required double phase, required bool second, required Widget child}) {
      return ValueListenableBuilder<double>(
        valueListenable: _cycles,
        builder: (context, cycles, child) {
          // La segunda tarjeta sale con otra fase y va ganando amplitud durante el primer ciclo, para no dar un salto al empezar.
          final amplitude = second ? math.min(1.0, cycles) : 1.0;
          final dy = 7 * amplitude * math.sin(2 * math.pi * (cycles + phase));
          return Transform.translate(offset: Offset(0, dy), child: child);
        },
        child: AuthRise(
          index: widget.index + (second ? 1 : 0),
          animation: widget.entrance,
          totalMillis: widget.entranceMillis,
          // El hueco que ocupa es el de la tarjeta ya reducida; la rotación y el vaivén se pintan fuera de él.
          child: Align(
            alignment: Alignment.topRight,
            widthFactor: scale,
            heightFactor: scale,
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.topRight,
              child: Transform.rotate(angle: angle * math.pi / 180, child: child),
            ),
          ),
        ),
      );
    }

    return ExcludeSemantics(
      child: IgnorePointer(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            card(
              angle: 4,
              phase: 0,
              second: false,
              child: const _FloatCard(icon: Icons.south_west_rounded, label: 'Ingreso', amount: '+312,40 €', accent: true),
            ),
            Padding(
              padding: EdgeInsets.only(right: 46 * scale),
              child: card(
                angle: -5,
                phase: 0.3,
                second: true,
                child: const _FloatCard(icon: Icons.coffee_outlined, label: 'Café', amount: '−2,80 €', accent: false),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatCard extends StatelessWidget {
  const _FloatCard({required this.icon, required this.label, required this.amount, required this.accent});

  final IconData icon;
  final String label;
  final String amount;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(20), boxShadow: c.shadow),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, size: 19, color: c.accent),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: TextStyle(fontSize: 11, color: c.muted)),
              Text(
                amount,
                style: displayStyle(14, weight: FontWeight.w600, color: accent ? c.accent : c.ink),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
