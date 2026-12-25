import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/ui/motion.dart';

// Control segmentado en forma de píldora: la cápsula verde suave se desliza bajo el segmento activo con la curva de la barra de navegación.
class ScopeSegmented<T> extends StatelessWidget {
  const ScopeSegmented({super.key, required this.value, required this.options, required this.onChanged});

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  static const height = 40.0;
  static const padding = 4.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final index = options.indexWhere((o) => o.$1 == value).clamp(0, options.length - 1);
    final duration = motionOff(context) ? Duration.zero : const Duration(milliseconds: 250);
    return Container(
      height: height,
      padding: const EdgeInsets.all(padding),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(height / 2), boxShadow: c.shadow),
      child: LayoutBuilder(
        builder: (context, box) {
          final segment = box.maxWidth / options.length;
          return Stack(
            children: [
              AnimatedPositioned(
                key: const Key('scope-indicator'),
                duration: duration,
                curve: springCurve,
                left: segment * index,
                width: segment,
                top: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular((height - padding * 2) / 2)),
                ),
              ),
              Row(
                children: [
                  for (final (i, option) in options.indexed)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == index,
                        label: option.$2,
                        excludeSemantics: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onChanged(option.$1),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  option.$2,
                                  key: Key('scope-label-$i'),
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: i == index ? FontWeight.w600 : FontWeight.w500,
                                    color: i == index ? c.accent : c.muted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

// Botón redondo de 40 dp (44 de zona táctil) con un punto de acento cuando hay filtros activos.
class FilterButton extends StatelessWidget {
  const FilterButton({super.key, required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      child: Semantics(
        button: true,
        label: 'Filtros',
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle, boxShadow: c.shadow),
                    child: Icon(Icons.tune, size: 20, color: c.ink),
                  ),
                  if (active)
                    Positioned(
                      top: 1,
                      right: 1,
                      child: Container(
                        key: const Key('filter-dot'),
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: c.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.surface, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
