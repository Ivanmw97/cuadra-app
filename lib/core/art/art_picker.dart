import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'art_painter.dart';
import 'art_specs.dart';

// Fila deslizable con las portadas de una familia; la elegida lleva un aro.
class ArtPicker extends StatelessWidget {
  const ArtPicker({super.key, required this.set, required this.value, required this.onChanged});

  final ArtSet set;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final specs = artSpecs[set]!;
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        itemCount: specs.length,
        separatorBuilder: (context, index) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final spec = specs[index];
          final selected = spec.id == value;
          return GestureDetector(
            onTap: () => onChanged(spec.id),
            child: Semantics(
              button: true,
              selected: selected,
              label: spec.name,
              child: SizedBox(
                width: 92,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(17),
                        border: Border.all(color: selected ? c.ink : Colors.transparent, width: 2),
                      ),
                      child: ArtSurface(set: set, id: spec.id, radius: 13, height: 52),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      spec.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: c.muted),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
