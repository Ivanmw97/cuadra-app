import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_colors.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/nav_metrics.dart';

export '../../core/ui/nav_metrics.dart' show navBottom;

const _navHeight = navHeight;
const _navInset = 16.0;
const _addSize = navPlusSize;
const _capsuleDuration = Duration(milliseconds: 320);

class _Tab {
  const _Tab(this.label, this.semantics, this.paths);

  final String label;
  final String semantics;
  final String paths;
}

const _tabs = [
  _Tab('Resumen', 'Resumen', '<path d="M3 11l9-8 9 8v9a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z"/>'),
  _Tab('Movim.', 'Movimientos', '<path d="M7 7h13M16 3l4 4-4 4M17 17H4M8 13l-4 4 4 4"/>'),
  _Tab(
    'Espacios',
    'Espacios',
    '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c0-3.6 2.9-6 6.5-6s6.5 2.4 6.5 6"/><path d="M16 4.6a3.5 3.5 0 0 1 0 6.8M18 14.3c2.2.7 3.5 2.6 3.5 5.7"/>',
  ),
  _Tab('Más', 'Más', '<circle cx="5" cy="12" r="1"/><circle cx="12" cy="12" r="1"/><circle cx="19" cy="12" r="1"/>'),
];

String _svg(String paths, Color color, {double stroke = 2.2}) {
  final hex = '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="$stroke" '
      'stroke-linecap="round" stroke-linejoin="round">$paths</svg>';
}

// Píldora oscura con cuatro destinos y degradado de fundido por debajo. El botón + va aparte para poder quedar por encima de la hoja.
class FloatingBar extends StatelessWidget {
  const FloatingBar({super.key, required this.index, required this.onSelect, this.hidden = false});

  final int index;
  final ValueChanged<int> onSelect;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottom = navBottom(context);
    return _Hideable(
      hidden: hidden,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 140 + bottom,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [c.bg.withValues(alpha: 0), c.bg],
                    stops: const [0, 0.62],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: _navInset,
            right: _navInset,
            bottom: bottom,
            height: _navHeight,
            child: _Bar(index: index, onSelect: onSelect),
          ),
        ],
      ),
    );
  }
}

// Fijo en el centro, 28 px por encima del borde de la barra.
class FloatingAddButton extends StatelessWidget {
  const FloatingAddButton({super.key, required this.onTap, this.hidden = false});

  final VoidCallback onTap;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: navBottom(context) + 28,
      child: _Hideable(
        hidden: hidden,
        child: Center(child: _AddButton(onTap: onTap)),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        // En pantallas estrechas las pestañas encogen para no pisar el botón central.
        final tabWidth = math.min(68.0, (width / 2 - _addSize / 2 - 8 - 1) / 2);
        double left(int i) => i < 2 ? 8.0 + i * (tabWidth + 2) : width - 8 - tabWidth - (3 - i) * (tabWidth + 2);
        final off = motionOff(context);
        return DecoratedBox(
          key: const Key('nav-bar'),
          decoration: BoxDecoration(color: c.navBg, borderRadius: BorderRadius.circular(32), boxShadow: c.navShadow),
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: off ? Duration.zero : _capsuleDuration,
                curve: springCurve,
                top: 6,
                left: left(index),
                width: tabWidth,
                height: 52,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: c.navCapsule, borderRadius: BorderRadius.circular(26)),
                ),
              ),
              for (var i = 0; i < _tabs.length; i++)
                Positioned(
                  top: 6,
                  left: left(i),
                  width: tabWidth,
                  height: 52,
                  child: _TabButton(key: Key('nav-tab-$i'), tab: _tabs[i], active: i == index, onTap: () => onSelect(i)),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({super.key, required this.tab, required this.active, required this.onTap});

  final _Tab tab;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final off = motionOff(context);
    return Semantics(
      button: true,
      selected: active,
      label: tab.semantics,
      excludeSemantics: true,
      child: Pressable(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: active ? 1.14 : 1,
                duration: off ? Duration.zero : _capsuleDuration,
                curve: springCurve,
                child: SvgPicture.string(_svg(tab.paths, active ? c.navAccent : c.navMuted), width: 22, height: 22),
              ),
              const SizedBox(height: 3),
              Text(
                tab.label,
                maxLines: 1,
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: active ? c.navActiveText : c.navMuted, height: 1.2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// El borde del color del fondo simula el recorte de la barra.
class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: 'Nuevo movimiento',
      excludeSemantics: true,
      child: Pressable(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            key: const Key('nav-add'),
            width: _addSize,
            height: _addSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.navAccent,
              border: Border.all(color: c.bg, width: 6),
              boxShadow: [BoxShadow(color: c.navAccent.withValues(alpha: 0.45), blurRadius: 24, offset: const Offset(0, 10))],
            ),
            child: Icon(Icons.add_rounded, size: 30, color: c.navOnAccent),
          ),
        ),
      ),
    );
  }
}

// La barra baja y se desvanece en 200 ms al apartarse (búsqueda activa), y no se puede pulsar mientras tanto.
class _Hideable extends StatelessWidget {
  const _Hideable({required this.hidden, required this.child});

  final bool hidden;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = motionOff(context) ? Duration.zero : const Duration(milliseconds: 200);
    return IgnorePointer(
      ignoring: hidden,
      child: ExcludeSemantics(
        excluding: hidden,
        child: AnimatedSlide(
          offset: hidden ? const Offset(0, 0.4) : Offset.zero,
          duration: duration,
          curve: Curves.easeOut,
          child: AnimatedOpacity(opacity: hidden ? 0 : 1, duration: duration, child: child),
        ),
      ),
    );
  }
}
