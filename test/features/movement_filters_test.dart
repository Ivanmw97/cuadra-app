import 'package:cuadra/core/theme/app_colors.dart';
import 'package:cuadra/core/theme/app_theme.dart';
import 'package:cuadra/core/theme/contrast.dart';
import 'package:cuadra/features/transactions/movement_tile.dart';
import 'package:cuadra/features/transactions/scope_filter.dart';
import 'package:cuadra/features/transactions/transactions_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fonts.dart';
import '../support/harness.dart';

const phones = [Phone(384, 832), Phone(412, 915), Phone(320, 640, scale: 1.15)];

Future<Harness> pump(WidgetTester tester, Phone phone, {bool dark = false, bool animations = false}) => pumpPhone(
  tester,
  phone,
  (_) => const TransactionsScreen(),
  withNav: true,
  theme: buildTheme(dark ? Brightness.dark : Brightness.light, AccentId.esmeralda),
  disableAnimations: !animations,
);

Rect indicator(WidgetTester tester) => tester.getRect(find.byKey(const Key('scope-indicator')));

Rect label(WidgetTester tester, int i) => tester.getRect(find.byKey(Key('scope-label-$i')));

void main() {
  setUpAll(loadRealisticFonts);

  for (final phone in phones) {
    for (final dark in [false, true]) {
      testWidgets('el control segmentado y el botón de filtros caben en una sola fila a $phone (${dark ? 'oscuro' : 'claro'})', (
        tester,
      ) async {
        final h = await pump(tester, phone, dark: dark);
        expect(h.problems.where((p) => p.contains('overflowed')), isEmpty);

        final segmented = tester.getRect(
          find.byType(ScopeSegmented<Object?>).evaluate().isEmpty
              ? find.byWidgetPredicate((w) => w.runtimeType.toString().startsWith('ScopeSegmented'))
              : find.byType(ScopeSegmented<Object?>),
        );
        final button = tester.getRect(find.byType(FilterButton));
        expect(segmented.height, 40);
        expect(button.width, 44, reason: 'zona táctil de 44 con un círculo de 40');
        expect((segmented.center.dy - button.center.dy).abs(), lessThan(1), reason: 'misma fila');
        expect(segmented.right, lessThanOrEqualTo(button.left));
        for (var i = 0; i < 3; i++) {
          final text = label(tester, i);
          expect(text.left, greaterThanOrEqualTo(segmented.left));
          expect(text.right, lessThanOrEqualTo(segmented.right));
        }
      });
    }
  }

  testWidgets('el indicador termina bajo el segmento activo y se desliza al cambiar', (tester) async {
    await pump(tester, samsung, animations: true);
    expect((indicator(tester).center.dx - label(tester, 0).center.dx).abs(), lessThan(3));

    await tester.tap(find.byKey(const Key('scope-label-2')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final mid = indicator(tester).center.dx;
    expect(mid, greaterThan(label(tester, 0).center.dx + 2), reason: 'ya se mueve');
    expect(mid, lessThan(label(tester, 2).center.dx - 2), reason: 'aún no ha llegado');
    await tester.pumpAndSettle();
    expect((indicator(tester).center.dx - label(tester, 2).center.dx).abs(), lessThan(3));

    await tester.tap(find.byKey(const Key('scope-label-1')));
    await tester.pumpAndSettle();
    expect((indicator(tester).center.dx - label(tester, 1).center.dx).abs(), lessThan(3));
  });

  testWidgets('con reducir movimiento el indicador salta directo', (tester) async {
    await pump(tester, samsung);
    await tester.tap(find.byKey(const Key('scope-label-1')));
    await tester.pump();
    expect((indicator(tester).center.dx - label(tester, 1).center.dx).abs(), lessThan(3));
  });

  testWidgets('cambiar de segmento actualiza la lista', (tester) async {
    await pump(tester, samsung);
    expect(find.byType(MovementTile), findsWidgets);
    final all = find.byType(MovementTile).evaluate().length;

    await tester.tap(find.byKey(const Key('scope-label-2')));
    await tester.pumpAndSettle();
    expect(find.byType(MovementTile), findsNothing, reason: 'en la demostración ningún movimiento viene de un espacio');
    expect(find.text('Nada con estos filtros'), findsOneWidget);

    await tester.tap(find.byKey(const Key('scope-label-1')));
    await tester.pumpAndSettle();
    expect(find.byType(MovementTile).evaluate().length, all, reason: 'todos son míos');
  });

  testWidgets('el punto del botón de filtros aparece solo con filtros activos', (tester) async {
    await pump(tester, samsung);
    expect(find.byKey(const Key('filter-dot')), findsNothing);

    await tester.tap(find.byType(FilterButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.expand_more).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gastos').last);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('filter-dot')), findsOneWidget);

    await tester.tap(find.byType(FilterButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quitar filtros'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('filter-dot')), findsNothing);
  });

  for (final dark in [false, true]) {
    testWidgets('colores del control con contraste de 4,5:1 (${dark ? 'oscuro' : 'claro'})', (tester) async {
      await pump(tester, samsung, dark: dark);
      final c = AppColors.of(dark ? Brightness.dark : Brightness.light, AccentId.esmeralda);
      final active = tester.widget<Text>(find.byKey(const Key('scope-label-0'))).style!.color!;
      final inactive = tester.widget<Text>(find.byKey(const Key('scope-label-1'))).style!.color!;
      final capsule =
          ((tester.widget<AnimatedPositioned>(find.byKey(const Key('scope-indicator'))).child as DecoratedBox).decoration as BoxDecoration)
              .color!;
      expect(active, c.accent);
      expect(inactive, c.muted);
      expect(capsule, c.accentSoft);
      expect(contrastRatio(active, capsule), greaterThanOrEqualTo(minContrast));
      expect(contrastRatio(inactive, c.surface), greaterThanOrEqualTo(minContrast));
    });
  }
}
