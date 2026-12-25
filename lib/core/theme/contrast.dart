import 'dart:math' as math;

import 'package:flutter/painting.dart';

const _light = Color(0xFFFFFFFF);
const _dark = Color(0xFF14201A);

// Contraste WCAG entre dos colores opacos (1 a 21).
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

// Texto legible sobre un fondo que el usuario ha elegido: color del texto y de los iconos, un secundario más suave y los fondos,
// oscurecidos o aclarados lo mínimo imprescindible si ni el blanco ni la tinta llegan a 4,5:1.
class Readable {
  const Readable({
    required this.text,
    required this.secondary,
    required this.backgrounds,
    this.scrimColor = const Color(0x00000000),
    this.scrimAlpha = 0,
  });

  final Color text;
  final Color secondary;
  final List<Color> backgrounds;
  // Capa que hay que pintar sobre una imagen (no sobre un color) para llegar al contraste: ya está aplicada en `backgrounds`.
  final Color scrimColor;
  final double scrimAlpha;

  // Misma sustitución para pintar un degradado o una capa.
  Color get background => backgrounds.first;
}

const minContrast = 4.5;

double _worst(Color text, List<Color> backgrounds) => backgrounds.map((b) => contrastRatio(text, b)).reduce(math.min);

Readable readableOn(List<Color> backgrounds, {Color light = _light, Color dark = _dark}) {
  final byLight = _worst(light, backgrounds);
  final byDark = _worst(dark, backgrounds);
  final useLight = byLight >= byDark;
  final text = useLight ? light : dark;
  var adjusted = backgrounds;
  var scrimAlpha = 0.0;
  var scrimColor = const Color(0x00000000);
  if (math.max(byLight, byDark) < minContrast) {
    // Se tiñe el fondo hacia negro (texto claro) o hacia blanco (texto oscuro) hasta llegar a 4,5:1.
    final target = useLight ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
    for (var step = 1; step <= 20; step++) {
      adjusted = [for (final b in backgrounds) Color.lerp(b, target, step * 0.04)!];
      scrimAlpha = step * 0.04;
      scrimColor = target;
      if (_worst(text, adjusted) >= minContrast) break;
    }
  }
  // El secundario mezcla el texto con el fondo; si pierde el 4,5:1 se queda en el color pleno.
  Color soft(double mix) => Color.lerp(text, adjusted.first, mix)!;
  var secondary = text;
  for (final mix in [0.25, 0.18, 0.1]) {
    final candidate = soft(mix);
    if (_worst(candidate, adjusted) >= minContrast) {
      secondary = candidate;
      break;
    }
  }
  return Readable(text: text, secondary: secondary, backgrounds: adjusted, scrimColor: scrimColor, scrimAlpha: scrimAlpha);
}
