import 'package:flutter/material.dart';

import 'contrast.dart';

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

// Tokens del lienzo "Cuadra móvil v2"; los nombres de acento coinciden con los de la web.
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
    required this.navBg,
    required this.navMuted,
    required this.navAccent,
    required this.navOnAccent,
    required this.navCapsule,
    required this.navActiveText,
    required this.navShadow,
    required this.heroGradient,
    required this.onHero,
    required this.onHeroMuted,
    required this.shadow,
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
  // Barra de navegación flotante: oscura en los dos temas; el acento se aclara para leerse sobre ella.
  final Color navBg;
  final Color navMuted;
  final Color navAccent;
  final Color navOnAccent;
  final Color navCapsule;
  final Color navActiveText;
  final List<BoxShadow> navShadow;
  final List<Color> heroGradient;
  // Texto sobre la tarjeta de saldo y la cabecera del acceso: se calcula para llegar a 4,5:1 con cualquier acento.
  final Color onHero;
  final Color onHeroMuted;
  final List<BoxShadow> shadow;
  // Paleta --cat-0 a --cat-7.
  final List<Color> categories;

  Color category(int index) => categories[index.abs() % categories.length];

  static const brandDeep = Color(0xFF0B3D2E);

  static AppColors of(Brightness brightness, AccentId accent) {
    final base = brightness == Brightness.dark ? _dark : _light;
    final override = (brightness == Brightness.dark ? _darkAccents : _lightAccents)[accent];
    final tinted = override == null
        ? base
        : base.copyWith(
            accent: override.$1,
            accentSoft: override.$2,
            onAccent: override.$3,
            // En claro la barra es blanca y el acento es el del usuario; en oscuro conserva su verde claro.
            navAccent: brightness == Brightness.dark ? _darkAccents[accent]!.$1 : override.$1,
            navOnAccent: brightness == Brightness.dark ? _darkAccents[accent]!.$3 : override.$3,
            navCapsule: brightness == Brightness.dark ? base.navCapsule : override.$2,
            navActiveText: brightness == Brightness.dark ? base.navActiveText : override.$1,
            heroGradient: _heroFor(override.$1),
          );
    final hero = readableOn(tinted.heroGradient);
    return tinted.copyWith(heroGradient: hero.backgrounds, onHero: hero.text, onHeroMuted: hero.secondary);
  }

  // Degradado de la tarjeta de saldo: el acento elegido, más oscuro al principio y más claro al final.
  static List<Color> _heroFor(Color accent) {
    final hsl = HSLColor.fromColor(accent);
    Color shift(double l) => hsl.withLightness((hsl.lightness + l).clamp(0.0, 1.0)).toColor();
    return [shift(-0.1), accent, shift(0.07)];
  }

  static const _light = AppColors(
    bg: Color(0xFFF4F2EC),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF14201A),
    muted: Color(0xFF626C66),
    line: Color(0xFFE8E5DD),
    hover: Color(0xFFEFECE4),
    accent: Color(0xFF0F6B4F),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFDDEEE5),
    neg: Color(0xFFB23A2B),
    negSoft: Color(0xFFF7E3DF),
    warn: Color(0xFF9A5C09),
    warnSoft: Color(0xFFF8EBD0),
    navBg: Color(0xFFFFFFFF),
    navMuted: Color(0xFF626C66),
    navAccent: Color(0xFF0F6B4F),
    navOnAccent: Color(0xFFFFFFFF),
    navCapsule: Color(0xFFDDEEE5),
    navActiveText: Color(0xFF0F6B4F),
    navShadow: [
      BoxShadow(color: Color(0x0F14201A), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x2414201A), blurRadius: 30, offset: Offset(0, 10)),
    ],
    heroGradient: [Color(0xFF0B4A37), Color(0xFF0F6B4F), Color(0xFF188A66)],
    onHero: Color(0xFFFFFFFF),
    onHeroMuted: Color(0xFFFFFFFF),
    shadow: [
      BoxShadow(color: Color(0x0A14201A), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x1214201A), blurRadius: 28, offset: Offset(0, 10)),
    ],
    categories: [
      Color(0xFF0F6B4F),
      Color(0xFF2F5D8A),
      Color(0xFFB7791F),
      Color(0xFFB3412A),
      Color(0xFF7A857E),
      Color(0xFF6B4FA0),
      Color(0xFF1E7F86),
      Color(0xFFB0407A),
    ],
  );

  static const _dark = AppColors(
    bg: Color(0xFF0E1512),
    surface: Color(0xFF17211C),
    ink: Color(0xFFEEF2EF),
    muted: Color(0xFF9AA79F),
    line: Color(0xFF26332C),
    hover: Color(0xFF1E2A24),
    accent: Color(0xFF3FBF92),
    onAccent: Color(0xFF06251B),
    accentSoft: Color(0xFF1D3A2E),
    neg: Color(0xFFE8806E),
    negSoft: Color(0xFF3A211D),
    warn: Color(0xFFE0A24A),
    warnSoft: Color(0xFF3A2E12),
    navBg: Color(0xFF202E27),
    navMuted: Color(0xFF9FB0A6),
    navAccent: Color(0xFF3DBE92),
    navOnAccent: Color(0xFF06241A),
    navCapsule: Color(0x24FFFFFF),
    navActiveText: Color(0xFFFFFFFF),
    navShadow: [BoxShadow(color: Color(0x520A140F), blurRadius: 34, offset: Offset(0, 14))],
    heroGradient: [Color(0xFF0A3D2E), Color(0xFF0C5A42), Color(0xFF14785A)],
    onHero: Color(0xFFFFFFFF),
    onHeroMuted: Color(0xFFFFFFFF),
    shadow: [
      BoxShadow(color: Color(0x4D000000), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x59000000), blurRadius: 28, offset: Offset(0, 10)),
    ],
    categories: [
      Color(0xFF4FC59A),
      Color(0xFF6FA3D8),
      Color(0xFFE0A93E),
      Color(0xFFF08A70),
      Color(0xFF8FA096),
      Color(0xFFA58BE0),
      Color(0xFF5FC3CB),
      Color(0xFFE07FB0),
    ],
  );

  // (acento, acento suave, texto sobre acento)
  static const _lightAccents = <AccentId, (Color, Color, Color)>{
    AccentId.azul: (Color(0xFF1F5FA8), Color(0xFFE1ECF8), Color(0xFFFFFFFF)),
    AccentId.violeta: (Color(0xFF6B4FA0), Color(0xFFECE6F6), Color(0xFFFFFFFF)),
    AccentId.ambar: (Color(0xFF9A5C09), Color(0xFFF8EBD0), Color(0xFFFFFFFF)),
    AccentId.rosa: (Color(0xFFA93B73), Color(0xFFF8E4EE), Color(0xFFFFFFFF)),
  };

  static const _darkAccents = <AccentId, (Color, Color, Color)>{
    AccentId.azul: (Color(0xFF6FA3D8), Color(0xFF1B2A3D), Color(0xFF0A1D33)),
    AccentId.violeta: (Color(0xFFA58BE0), Color(0xFF2A2240), Color(0xFF1A1230)),
    AccentId.ambar: (Color(0xFFE0A93E), Color(0xFF3A2E12), Color(0xFF2B1C03)),
    AccentId.rosa: (Color(0xFFE07FB0), Color(0xFF3A1D2C), Color(0xFF2D0D1F)),
  };

  @override
  AppColors copyWith({
    Color? accent,
    Color? accentSoft,
    Color? onAccent,
    Color? navAccent,
    Color? navOnAccent,
    Color? navCapsule,
    Color? navActiveText,
    List<Color>? heroGradient,
    Color? onHero,
    Color? onHeroMuted,
  }) => AppColors(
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
    navBg: navBg,
    navMuted: navMuted,
    navAccent: navAccent ?? this.navAccent,
    navOnAccent: navOnAccent ?? this.navOnAccent,
    navCapsule: navCapsule ?? this.navCapsule,
    navActiveText: navActiveText ?? this.navActiveText,
    navShadow: navShadow,
    heroGradient: heroGradient ?? this.heroGradient,
    onHero: onHero ?? this.onHero,
    onHeroMuted: onHeroMuted ?? this.onHeroMuted,
    shadow: shadow,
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
      navBg: mix(navBg, other.navBg),
      navMuted: mix(navMuted, other.navMuted),
      navAccent: mix(navAccent, other.navAccent),
      navOnAccent: mix(navOnAccent, other.navOnAccent),
      navCapsule: mix(navCapsule, other.navCapsule),
      navActiveText: mix(navActiveText, other.navActiveText),
      navShadow: BoxShadow.lerpList(navShadow, other.navShadow, t) ?? navShadow,
      heroGradient: [for (var i = 0; i < heroGradient.length; i++) mix(heroGradient[i], other.heroGradient[i])],
      onHero: mix(onHero, other.onHero),
      onHeroMuted: mix(onHeroMuted, other.onHeroMuted),
      shadow: BoxShadow.lerpList(shadow, other.shadow, t) ?? shadow,
      categories: [for (var i = 0; i < categories.length; i++) mix(categories[i], other.categories[i])],
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
