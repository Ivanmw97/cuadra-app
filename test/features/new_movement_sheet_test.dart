import 'package:cuadra/data/repositories/memory_repository.dart';
import 'package:cuadra/data/repositories/repository.dart';
import 'package:cuadra/dev/mock_data.dart';
import 'package:cuadra/domain/models/movement.dart';
import 'package:cuadra/features/shell/new_movement_sheet.dart';
import 'package:cuadra/features/transactions/movement_form.dart';
import 'package:cuadra/providers/highlight.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

Widget opener(BuildContext context) => Scaffold(
  body: Center(
    child: ElevatedButton(onPressed: () => showNewMovementSheet(context), child: const Text('abrir')),
  ),
);

ProviderContainer containerOf(WidgetTester tester) => ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

class _Failing extends Repositories {
  _Failing(Repositories base)
    : super(
        movements: _FailingMovements(),
        accounts: base.accounts,
        categories: base.categories,
        budgets: base.budgets,
        recurring: base.recurring,
        debts: base.debts,
        goals: base.goals,
      );
}

class _FailingMovements extends MemoryRepository<Movement> {
  _FailingMovements() : super(Movement.codec);

  @override
  Future<Movement> add(Movement draft) => throw StateError('sin conexión');
}

void main() {
  for (final phone in [const Phone(320, 640, scale: 1.15), const Phone(360, 740, scale: 1.15), const Phone(412, 915, scale: 1.15)]) {
    testWidgets('la hoja cabe entera a $phone: Guardar sobre la barra de gestos con 16 dp y teclas de 44 o más', (tester) async {
      final h = await pumpPhone(tester, phone, opener);
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(h.problems.where((p) => p.contains('overflowed')), isEmpty);

      final save = tester.getRect(find.text('Guardar gasto'));
      expect(save.bottom, lessThanOrEqualTo(phone.height - 48 - 16 + 0.5), reason: 'sobre la barra de gestos');
      expect(save.top, greaterThan(0));
      for (final key in ['1', '5', '0', 'Coma', 'Borrar']) {
        final rect = tester.getRect(find.bySemanticsLabel(key));
        expect(rect.height, greaterThanOrEqualTo(44), reason: 'tecla $key');
        expect(rect.bottom, lessThan(save.top), reason: 'tecla $key sobre Guardar');
      }
    });
  }

  testWidgets('con el teclado del sistema abierto Guardar sigue visible', (tester) async {
    await pumpPhone(tester, const Phone(360, 740, scale: 1.15), opener);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    final save = tester.getRect(find.text('Guardar gasto'));
    expect(save.bottom, lessThanOrEqualTo(740 - 300));
    expect(save.top, greaterThan(0));
  });

  testWidgets('guardar cierra la hoja y deja el movimiento nuevo resaltado', (tester) async {
    final h = await pumpPhone(tester, samsung, opener);
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    for (final key in ['1', '2']) {
      await tester.tap(find.bySemanticsLabel(key));
    }
    await tester.tap(find.text('Detalles'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Compra');
    final before = (h.repos.movements as MemoryRepository<Movement>).items.length;
    await tester.tap(find.text('Guardar gasto'));
    await tester.pumpAndSettle();

    expect(find.byType(MovementForm), findsNothing);
    final items = (h.repos.movements as MemoryRepository<Movement>).items;
    expect(items.length, before + 1);
    expect(containerOf(tester).read(highlightedMovementProvider), items.last.id);
    await tester.pump(const Duration(seconds: 4));
    expect(containerOf(tester).read(highlightedMovementProvider), isNull);
  });

  testWidgets('si falla el guardado la hoja no se cierra y muestra el error', (tester) async {
    await pumpPhone(tester, samsung, opener, repositories: _Failing(buildMockRepositories()));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('5'));
    await tester.tap(find.text('Detalles'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Compra');
    await tester.tap(find.text('Guardar gasto'));
    await tester.pumpAndSettle();

    expect(find.byType(MovementForm), findsOneWidget);
    expect(find.text('Ha ocurrido un error. Inténtalo de nuevo.'), findsOneWidget);
  });

  testWidgets('el botón Cerrar cierra la hoja', (tester) async {
    await pumpPhone(tester, samsung, opener);
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.byType(MovementForm), findsNothing);
  });
}
