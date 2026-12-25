import 'package:cuadra/data/repositories/memory_repository.dart';
import 'package:cuadra/dev/mock_data.dart';
import 'package:cuadra/domain/models/movement.dart';
import 'package:cuadra/features/shell/new_movement_sheet.dart';
import 'package:cuadra/features/transactions/movement_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fonts.dart';
import '../support/harness.dart';

final _movement = (buildMockRepositories().movements as MemoryRepository<Movement>).items.firstWhere(
  (m) => m.transferId == null && m.spaceId == null && m.cardId == null,
);

Widget addOpener(BuildContext context) => Scaffold(
  body: Center(
    child: ElevatedButton(onPressed: () => showMovementSheet(context), child: const Text('abrir')),
  ),
);

Widget editOpener(BuildContext context) => Scaffold(
  body: Center(
    child: ElevatedButton(
      onPressed: () => showMovementSheet(context, editing: _movement),
      child: const Text('abrir'),
    ),
  ),
);

Finder field() => find.byType(TextField);

const phones = [Phone(384, 832, scale: 1.15), Phone(320, 640, scale: 1.15)];

void main() {
  setUpAll(loadRealisticFonts);

  group('el detalle va siempre a la vista, en el alta y en la edición', () {
    for (final (name, opener) in [('alta', addOpener), ('edición', editOpener)]) {
      testWidgets('$name: visible sin desplegar nada, justo bajo el importe y antes de categoría, cuenta y fecha', (tester) async {
        await pumpPhone(tester, samsung, opener);
        await tester.tap(find.text('abrir'));
        await tester.pumpAndSettle();

        expect(find.text('Detalles'), findsNothing, reason: 'ya no hay desplegable');
        expect(field(), findsOneWidget);
        expect(find.text('Descripción'), findsOneWidget);
        final amount = tester.getRect(find.textContaining('€').first);
        final detail = tester.getRect(field());
        final chips = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_Chip');
        expect(chips, findsAtLeastNWidgets(2));
        final category = tester.getRect(chips.first);
        final date = tester.getRect(chips.last);
        final save = tester.getRect(find.text(name == 'alta' ? 'Guardar gasto' : 'Guardar cambios'));
        expect(detail.top, greaterThan(amount.bottom), reason: 'detalle bajo el importe');
        expect(category.top, greaterThan(detail.bottom), reason: 'chips bajo el detalle');
        expect(save.top, greaterThan(date.bottom), reason: 'Guardar al final');
      });
    }

    testWidgets('en la edición el campo viene relleno', (tester) async {
      await pumpPhone(tester, samsung, editOpener);
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field()).controller!.text, _movement.description);
    });
  });

  for (final phone in phones) {
    for (final (name, opener, save) in [('alta', addOpener, 'Guardar gasto'), ('edición', editOpener, 'Guardar cambios')]) {
      testWidgets('$name con el teclado del sistema (300 dp) a $phone: sin desbordes, campo y Guardar visibles y pulsables', (
        tester,
      ) async {
        final h = await pumpPhone(tester, phone, opener);
        await tester.tap(find.text('abrir'));
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.resetViewInsets);
        await tester.tap(field());
        await tester.pumpAndSettle();

        expect(h.problems.where((p) => p.contains('overflowed')), isEmpty);
        expect(tester.takeException(), isNull);
        final limit = phone.height - 300;
        final input = tester.getRect(field());
        expect(input.top, greaterThan(0));
        expect(input.bottom, lessThanOrEqualTo(limit), reason: 'el campo enfocado queda sobre el teclado');
        final button = tester.getRect(find.text(save));
        expect(button.bottom, lessThanOrEqualTo(limit), reason: 'Guardar queda sobre el teclado');
        expect(find.text(save).hitTestable(), findsOneWidget);
        expect(find.bySemanticsLabel('Coma'), findsNothing, reason: 'el teclado numérico propio no sale con el del sistema');
      });
    }

    testWidgets('alta sin teclado a $phone: se ve entera, con el detalle y el teclado numérico', (tester) async {
      final h = await pumpPhone(tester, phone, addOpener);
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(h.problems.where((p) => p.contains('overflowed')), isEmpty);
      expect(field(), findsOneWidget);
      final save = tester.getRect(find.text('Guardar gasto'));
      expect(save.bottom, lessThanOrEqualTo(phone.height - 48 - 16 + 0.5));
      for (final key in ['1', '0', 'Coma', 'Borrar']) {
        final rect = tester.getRect(find.bySemanticsLabel(key));
        // Con el detalle visible, en 320×640 con fuente grande las teclas quedan algo por debajo de 40 dp.
        expect(rect.height, greaterThanOrEqualTo(phone.height < 700 ? 36 : 42), reason: 'tecla $key');
        expect(rect.bottom, lessThan(save.top));
      }
    });
  }

  testWidgets('sin detalle: error bajo el campo, el foco va al campo y la hoja no se cierra', (tester) async {
    await pumpPhone(tester, samsung, addOpener);
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('5'));
    await tester.tap(find.text('Guardar gasto'));
    await tester.pumpAndSettle();

    expect(find.byType(MovementForm), findsOneWidget);
    final error = tester.getRect(find.text('Añade una descripción.'));
    expect(error.top, greaterThanOrEqualTo(tester.getRect(find.byType(EditableText)).bottom), reason: 'el error va bajo el campo');
    expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);
  });

  testWidgets('con el detalle escrito se guarda y la hoja se cierra', (tester) async {
    final h = await pumpPhone(tester, samsung, addOpener);
    final before = (h.repos.movements as MemoryRepository<Movement>).items.length;
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('5'));
    await tester.enterText(field(), 'Compra');
    await tester.tap(find.text('Guardar gasto'));
    await tester.pumpAndSettle();

    final items = (h.repos.movements as MemoryRepository<Movement>).items;
    expect(items.length, before + 1);
    expect(items.last.description, 'Compra');
    expect(find.byType(MovementForm), findsNothing);
  });

  testWidgets('al editar, guardar cambia el detalle', (tester) async {
    final h = await pumpPhone(tester, samsung, editOpener);
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.enterText(field(), 'Cambiado');
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    final items = (h.repos.movements as MemoryRepository<Movement>).items;
    expect(items.firstWhere((m) => m.id == _movement.id).description, 'Cambiado');
  });
}
