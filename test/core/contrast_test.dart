import 'package:cuadra/core/art/art_painter.dart';
import 'package:cuadra/core/art/art_specs.dart';
import 'package:cuadra/core/banks.dart';
import 'package:cuadra/core/theme/app_colors.dart';
import 'package:cuadra/core/theme/contrast.dart';
import 'package:cuadra/features/accounts/account_card.dart';
import 'package:cuadra/domain/models/account.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const modes = [Brightness.light, Brightness.dark];

void main() {
  group('colores que elige el usuario', () {
    test('cuentas: texto e iconos llegan a 4,5:1 con cada color de la paleta, cada banco, cada acento y en los dos modos', () {
      for (final accent in AccentId.values) {
        for (final mode in modes) {
          final c = AppColors.of(mode, accent);
          for (final bank in <String?>[null, ...banks]) {
            for (var color = 0; color < c.categories.length; color++) {
              final account = Account(id: 'a', name: 'x', kind: AccountKind.checking, initialCents: 0, color: color, bank: bank);
              final look = accountLook(c, account);
              for (final stop in look.gradient.colors) {
                final reason = '$accent $mode ${bank ?? 'sin banco'} color $color';
                expect(contrastRatio(look.tone.text, stop), greaterThanOrEqualTo(minContrast), reason: 'texto: $reason');
                expect(contrastRatio(look.tone.secondary, stop), greaterThanOrEqualTo(minContrast), reason: 'secundario: $reason');
              }
            }
          }
        }
      }
    });

    test('tarjetas de crédito, préstamos, metas y espacios: el texto de cada portada llega a 4,5:1', () {
      for (final set in ArtSet.values) {
        for (final spec in artSpecs[set]!) {
          final tone = artTone(spec);
          final shown = Color.lerp(spec.base, tone.scrimColor, tone.scrimAlpha)!;
          expect(
            contrastRatio(tone.text, tone.scrimAlpha > 0 ? shown : spec.base),
            greaterThanOrEqualTo(minContrast),
            reason: '${set.name}/${spec.id}',
          );
        }
      }
    });

    test('tarjeta de saldo y cabecera del acceso: el texto llega a 4,5:1 con todos los acentos, en claro y oscuro', () {
      for (final accent in AccentId.values) {
        for (final mode in modes) {
          final c = AppColors.of(mode, accent);
          for (final stop in c.heroGradient) {
            expect(contrastRatio(c.onHero, stop), greaterThanOrEqualTo(minContrast), reason: '$accent $mode');
            expect(contrastRatio(c.onHeroMuted, stop), greaterThanOrEqualTo(minContrast), reason: '$accent $mode apagado');
          }
        }
      }
    });

    test('readableOn elige texto claro sobre fondos oscuros y oscuro sobre claros, y corrige los intermedios', () {
      expect(readableOn(const [Color(0xFF101010)]).text, const Color(0xFFFFFFFF));
      expect(readableOn(const [Color(0xFFF0F0F0)]).text, const Color(0xFF14201A));
      final mid = readableOn(const [Color(0xFFDB379A)]);
      expect(contrastRatio(mid.text, mid.backgrounds.first), greaterThanOrEqualTo(minContrast));
    });
  });

  group('tokens del tema', () {
    test('texto y fondos de las tarjetas llegan a 4,5:1 en claro y oscuro con cada acento', () {
      for (final accent in AccentId.values) {
        for (final mode in modes) {
          final c = AppColors.of(mode, accent);
          void check(String name, Color fg, Color bg) =>
              expect(contrastRatio(fg, bg), greaterThanOrEqualTo(minContrast), reason: '$name ($accent, $mode)');
          check('tinta sobre tarjeta', c.ink, c.surface);
          check('apagado sobre tarjeta', c.muted, c.surface);
          check('apagado sobre fondo', c.muted, c.bg);
          check('acento sobre tarjeta', c.accent, c.surface);
          check('acento sobre suave', c.accent, c.accentSoft);
          check('negativo sobre tarjeta', c.neg, c.surface);
          check('aviso sobre tarjeta', c.warn, c.surface);
          check('apagado de la barra', c.navMuted, c.navBg);
          check('texto activo de la barra', c.navActiveText, Color.alphaBlend(c.navCapsule, c.navBg));
          check('icono del botón +', c.navOnAccent, c.navAccent);
        }
      }
    });

    test('barra de navegación en claro: superficie blanca, cápsula verde suave, icono verde; en oscuro no cambia', () {
      final light = AppColors.of(Brightness.light, AccentId.esmeralda);
      expect(light.navBg, const Color(0xFFFFFFFF));
      expect(light.navCapsule, const Color(0xFFDDEEE5));
      expect(light.navAccent, const Color(0xFF0F6B4F));
      expect(light.navMuted, light.muted);
      final dark = AppColors.of(Brightness.dark, AccentId.esmeralda);
      expect(dark.navBg, const Color(0xFF202E27));
      expect(dark.navAccent, const Color(0xFF3DBE92));
      expect(dark.navActiveText, const Color(0xFFFFFFFF));
    });
  });
}
