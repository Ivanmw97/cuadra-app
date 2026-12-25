import 'package:cuadra/core/theme/app_colors.dart';
import 'package:cuadra/features/transactions/movement_tile.dart';
import 'package:cuadra/features/transactions/scope_filter.dart';
import 'package:cuadra/providers/search_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fonts.dart';
import '../support/harness.dart';
import '../support/pixels.dart';

Future<void> openSearch(WidgetTester tester, Phone phone, {bool dark = false}) async {
  await pumpApp(tester, phone, dark: dark);
  await tester.tap(find.byKey(const Key('nav-tab-1')));
  await tester.pumpAndSettle();
  await tester.tap(roundButton('Buscar'));
  await tester.pumpAndSettle();
}

Future<void> type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}

bool searching(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp))).read(movementSearchActiveProvider);

void expectNavGone(WidgetTester tester) {
  for (final key in navKeys) {
    expect(find.byKey(key).hitTestable(), findsNothing, reason: '$key no se puede pulsar durante la búsqueda');
  }
}

void main() {
  setUpAll(loadRealisticFonts);

  group('apertura y cierre', () {
    testWidgets('la lupa convierte el título en un campo con foco, sin abrir otra pantalla, y la barra se aparta', (tester) async {
      await pumpApp(tester, samsung);
      await tester.tap(find.byKey(const Key('nav-tab-1')));
      await tester.pumpAndSettle();
      expect(find.text('Movimientos'), findsOneWidget);
      final where = location(tester);

      await tester.tap(roundButton('Buscar'));
      await tester.pumpAndSettle();

      expect(location(tester), where, reason: 'no se abre otra ruta');
      expect(find.text('Movimientos'), findsNothing);
      expect(find.byKey(const Key('search-field')), findsOneWidget);
      expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.byKey(const Key('scope-label-0')), findsOneWidget, reason: 'el segmentado se queda debajo');
      expect(find.byType(FilterButton), findsOneWidget);
      expectNavGone(tester);
    });

    testWidgets('Cancelar restaura la cabecera y la lista, limpia el texto y la barra vuelve', (tester) async {
      await openSearch(tester, samsung);
      final all = find.byType(MovementTile).evaluate().length;
      await type(tester, 'caf');
      expect(find.byType(MovementTile).evaluate().length, lessThan(all));

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.text('Movimientos'), findsOneWidget);
      expect(find.byKey(const Key('search-field')), findsNothing);
      expect(find.byType(MovementTile).evaluate().length, all);
      expect(searching(tester), isFalse);
      for (final key in navKeys.where((k) => k != const Key('nav-bar'))) {
        expect(find.byKey(key).hitTestable(), findsOneWidget, reason: 'al cancelar vuelve $key');
      }
      await tester.tap(roundButton('Buscar'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty, reason: 'la búsqueda se limpió');
    });

    testWidgets('atrás cancela la búsqueda', (tester) async {
      await openSearch(tester, samsung);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Movimientos'), findsOneWidget);
      expect(searching(tester), isFalse);
    });

    testWidgets('el botón de borrar vacía el campo y deja la lista entera', (tester) async {
      await openSearch(tester, samsung);
      final all = find.byType(MovementTile).evaluate().length;
      await type(tester, 'caf');
      await tester.tap(find.byTooltip('Borrar'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
      expect(find.byType(MovementTile).evaluate().length, all);
    });
  });

  group('filtrado', () {
    testWidgets('espera unos 250 ms antes de filtrar', (tester) async {
      await openSearch(tester, samsung);
      await tester.enterText(find.byType(TextField), 'caf');
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Taxi'), findsOneWidget, reason: 'aún no se ha aplicado');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('Taxi'), findsNothing);
    });

    testWidgets('busca en el detalle, la categoría, la cuenta y el importe', (tester) async {
      await openSearch(tester, samsung);

      await type(tester, 'compra');
      expect(find.textContaining('Compra semanal', findRichText: true), findsOneWidget);
      expect(find.text('Taxi'), findsNothing);

      await type(tester, 'ocio');
      expect(find.text('Cine'), findsOneWidget, reason: 'por categoría');
      expect(find.text('Taxi'), findsNothing);

      await type(tester, 'efectivo');
      expect(find.text('Café'), findsOneWidget, reason: 'por cuenta');
      expect(find.text('Taxi'), findsNothing);

      for (final amount in ['13,5', '13.5', '13,50']) {
        await type(tester, amount);
        expect(find.text('Taxi'), findsOneWidget, reason: 'por importe «$amount»');
        expect(find.text('Café'), findsNothing);
      }
    });

    testWidgets('no distingue mayúsculas ni tildes', (tester) async {
      await openSearch(tester, samsung);
      for (final query in ['cafe', 'CAFÉ', 'Cafe', 'cAfÉ']) {
        await type(tester, query);
        expect(find.textContaining('Caf', findRichText: true), findsWidgets, reason: query);
        expect(find.text('Taxi'), findsNothing, reason: query);
      }
    });

    testWidgets('se combina con el segmentado sin sustituirlo', (tester) async {
      await openSearch(tester, samsung);
      await type(tester, 'caf');
      await tester.tap(find.byKey(const Key('scope-label-1')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Caf', findRichText: true), findsWidgets, reason: 'Míos y café');

      await tester.tap(find.byKey(const Key('scope-label-2')));
      await tester.pumpAndSettle();
      expect(find.byType(MovementTile), findsNothing, reason: 'Espacios y café: ninguno');
      expect(find.text('Sin resultados'), findsOneWidget);
    });

    testWidgets('muestra cuántos resultados hay y resalta la coincidencia en el detalle', (tester) async {
      await openSearch(tester, samsung);
      await type(tester, 'caf');
      expect(find.text('1 resultado'), findsOneWidget);
      final highlighted = find.byWidgetPredicate((w) {
        if (w is! RichText) return false;
        var found = false;
        w.text.visitChildren((span) {
          if (span is TextSpan && span.style?.backgroundColor != null && span.text == 'Caf') found = true;
          return true;
        });
        return found;
      });
      expect(highlighted, findsOneWidget);

      await type(tester, 'a');
      expect(find.textContaining(RegExp(r'^\d+ resultados$')), findsOneWidget);
    });

    testWidgets('sin resultados: estado vacío con el texto buscado y opción de borrarlo', (tester) async {
      await openSearch(tester, samsung);
      final all = find.byType(MovementTile).evaluate().length;
      await type(tester, 'zzzz');
      expect(find.text('Sin resultados'), findsOneWidget);
      expect(find.text('Nada coincide con «zzzz».'), findsOneWidget);
      expect(find.text('0 resultados'), findsOneWidget);

      await tester.tap(find.text('Borrar búsqueda'));
      await tester.pumpAndSettle();
      expect(find.text('Sin resultados'), findsNothing);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
      expect(find.byType(MovementTile).evaluate().length, all);
    });
  });

  group('teclado', () {
    for (final phone in [samsung, narrow]) {
      for (final dark in [false, true]) {
        testWidgets(
          'con el teclado abierto a $phone (${dark ? 'oscuro' : 'claro'}) no hay desbordes y los resultados se desplazan sobre él',
          (tester) async {
            await openSearch(tester, phone, dark: dark);
            tester.view.viewInsets = const FakeViewPadding(bottom: 300);
            addTearDown(tester.view.resetViewInsets);
            await type(tester, 'a');
            expect(tester.takeException(), isNull);

            expect(find.byType(MovementTile), findsWidgets);
            await scrollToEnd(tester);
            final last = find.byType(MovementTile).last;
            expect(
              tester.getRect(last).bottom,
              lessThanOrEqualTo(phone.height - 300),
              reason: 'el último resultado queda sobre el teclado',
            );
            expect(last.hitTestable(), findsOneWidget);
            expectNavGone(tester);
          },
        );

        testWidgets('con el teclado abierto no queda ninguna banda de otro color (${dark ? 'oscuro' : 'claro'})', (tester) async {
          await openSearch(tester, samsung, dark: dark);
          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          addTearDown(tester.view.resetViewInsets);
          await type(tester, 'a');
          final c = AppColors.of(dark ? Brightness.dark : Brightness.light, AccentId.esmeralda);

          bool close(int pixel, Color color) {
            int ch(int v, int shift) => (v >> shift) & 0xFF;
            final target = color.toARGB32();
            return [16, 8, 0].every((s) => (ch(pixel, s) - ch(target, s)).abs() <= 3);
          }

          final shot = await capturePixels(tester);
          final card = tester.getRect(find.ancestor(of: find.byType(MovementGroups), matching: find.byType(Container)).first);
          // Columna dentro del relleno de la tarjeta: tiene que ser siempre el color de la tarjeta, de arriba abajo (si no, hay una banda encima).
          final x = (card.left + 4).round();
          final bottom = (card.bottom < samsung.height - 300 ? card.bottom : samsung.height - 300.0) - 30;
          for (var y = card.top.round() + 30; y < bottom; y += 4) {
            expect(close(pixelAt(shot, x, y), c.surface), isTrue, reason: 'y=$y dentro de la tarjeta no es el color de la tarjeta');
          }
          // Por debajo de los resultados y hasta abajo del todo, el fondo de la app.
          await type(tester, 'caf');
          final shot2 = await capturePixels(tester);
          final card2 = tester.getRect(find.ancestor(of: find.byType(MovementGroups), matching: find.byType(Container)).first);
          for (var y = card2.bottom.round() + 40; y < samsung.height - 1; y += 10) {
            expect(close(pixelAt(shot2, samsung.width ~/ 2, y), c.bg), isTrue, reason: 'y=$y debajo de los resultados no es el fondo');
          }
        });
      }
    }
  });
}
