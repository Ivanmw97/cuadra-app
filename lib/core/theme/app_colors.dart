import 'package:flutter/material.dart';

enum AccentId {
  esmeralda('Esmeralda', Color(0xFF0F6B4F)),
  azul('Azul', Color(0xFF1F5FA8)),
  violeta('Violeta', Color(0xFF6B4FA0)),
  ambar('Ámbar', Color(0xFFA8650B)),
  rosa('Rosa', Color(0xFFB0407A));

  const AccentId(this.label, this.swatch);

  final String label;
  final Color swatch;

  static AccentId parse(String? value) => AccentId.values.firstWhere((a) => a.name == value, orElse: () => AccentId.esmeralda);
}

// Mismos tokens que la web (src/styles/main.css), para que las dos apps se vean igual.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.line,
    required this.hover,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.neg,
    required this.negSoft,
    required this.warn,
    required this.warnSoft,
    required this.categories,
  });

  final Color bg;
  final Color surface;
  final Color ink;
  final Color muted;
  final Color line;
  final Color hover;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color neg;
  final Color negSoft;
  final Color warn;
  final Color warnSoft;
  // Paleta --cat-0 a --cat-7.
  final List<Color> categories;

  Color category(int index) => categories[index.abs() % categories.length];

  static const brandDeep = Color(0xFF0B3D2E);

  static AppColors of(Brightness brightness, AccentId accent) {
    final base = brightness == Brightness.dark ? _dark : _light;
    final override = (brightness == Brightness.dark ? _darkAccents : _lightAccents)[accent];
    if (override == null) return base;
    return base.copyWith(accent: override.$1, accentSoft: override.$2, onAccent: override.$3);
  }

  static const _light = AppColors(
    bg: Color(0xFFF5F3EE),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF17211C),
    muted: Color(0xFF5A655E),
    line: Color(0xFFE2DED3),
    hover: Color(0xFFEFECE4),
    accent: Color(0xFF0F6B4F),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFE2F0E9),
    neg: Color(0xFFB3412A),
    negSoft: Color(0xFFF8E7E1),
    warn: Color(0xFF8A5A0B),
    warnSoft: Color(0xFFF8EBD0),
    categories: [
      Color(0xFF0F6B4F), Color(0xFF2F5D8A), Color(0xFFB7791F), Color(0xFFB3412A),
      Color(0xFF7A857E), Color(0xFF6B4FA0), Color(0xFF1E7F86), Color(0xFFB0407A),
    ],
  );

  static const _dark = AppColors(
    bg: Color(0xFF0E1512),
    surface: Color(0xFF17201B),
    ink: Color(0xFFECF2EE),
    muted: Color(0xFFA3B1A8),
    line: Color(0xFF28352D),
    hover: Color(0xFF1E2A24),
    accent: Color(0xFF4FC59A),
    onAccent: Color(0xFF06251B),
    accentSoft: Color(0xFF1B3027),
    neg: Color(0xFFF08A70),
    negSoft: Color(0xFF3A2119),
    warn: Color(0xFFE0A93E),
    warnSoft: Color(0xFF3A2E12),
    categories: [
      Color(0xFF4FC59A), Color(0xFF6FA3D8), Color(0xFFE0A93E), Color(0xFFF08A70),
      Color(0xFF8FA096), Color(0xFFA58BE0), Color(0xFF5FC3CB), Color(0xFFE07FB0),
    ],
  );

  // (acento, acento suave, texto sobre acento)
  static const _lightAccents = <AccentId, (Color, Color, Color)>{
    AccentId.azul: (Color(0xFF1F5FA8), Color(0xFFE1ECF8), Color(0xFFFFFFFF)),
    AccentId.violeta: (Color(0xFF6B4FA0), Color(0xFFECE6F6), Color(0xFFFFFFFF)),
    AccentId.ambar: (Color(0xFFA8650B), Color(0xFFF8EBD0), Color(0xFFFFFFFF)),
    AccentId.rosa: (Color(0xFFB0407A), Color(0xFFF8E4EE), Color(0xFFFFFFFF)),
  };

  static const _darkAccents = <AccentId, (Color, Color, Color)>{
    AccentId.azul: (Color(0xFF6FA3D8), Color(0xFF1B2A3D), Color(0xFF0A1D33)),
    AccentId.violeta: (Color(0xFFA58BE0), Color(0xFF2A2240), Color(0xFF1A1230)),
    AccentId.ambar: (Color(0xFFE0A93E), Color(0xFF3A2E12), Color(0xFF2B1C03)),
    AccentId.rosa: (Color(0xFFE07FB0), Color(0xFF3A1D2C), Color(0xFF2D0D1F)),
  };

  @override
  AppColors copyWith({Color? accent, Color? accentSoft, Color? onAccent}) => AppColors(
        bg: bg,
        surface: surface,
        ink: ink,
        muted: muted,
        line: line,
        hover: hover,
        accent: accent ?? this.accent,
        onAccent: onAccent ?? this.onAccent,
        accentSoft: accentSoft ?? this.accentSoft,
        neg: neg,
        negSoft: negSoft,
        warn: warn,
        warnSoft: warnSoft,
        categories: categories,
      );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      bg: mix(bg, other.bg),
      surface: mix(surface, other.surface),
      ink: mix(ink, other.ink),
      muted: mix(muted, other.muted),
      line: mix(line, other.line),
      hover: mix(hover, other.hover),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      accentSoft: mix(accentSoft, other.accentSoft),
      neg: mix(neg, other.neg),
      negSoft: mix(negSoft, other.negSoft),
      warn: mix(warn, other.warn),
      warnSoft: mix(warnSoft, other.warnSoft),
      categories: [for (var i = 0; i < categories.length; i++) mix(categories[i], other.categories[i])],
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
