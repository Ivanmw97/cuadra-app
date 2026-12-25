import 'package:cuadra/core/theme/app_colors.dart';
import 'package:cuadra/core/theme/app_theme.dart';
import 'package:cuadra/core/theme/theme_prefs.dart';
import 'package:cuadra/data/repositories/memory_repository.dart';
import 'package:cuadra/domain/models/movement.dart';
import 'package:cuadra/features/transactions/movement_form.dart';
import 'package:cuadra/providers/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

Future<MemoryRepository<Movement>> pumpForm(WidgetTester tester, {int accounts = 2}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(390, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repos = memoryRepositories(
    accounts: [
      account(id: 'a1', name: 'Principal', main: true),
      if (accounts > 1) account(id: 'a2', name: 'Ahorro'),
    ],
    categories: [category(id: 'c1', name: 'Comida')],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        repositoriesProvider.overrideWithValue(repos),
        sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
      ],
      child: MaterialApp(
        theme: buildTheme(Brightness.light, AccentId.esmeralda),
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child!),
        home: const Scaffold(body: SingleChildScrollView(child: MovementForm())),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repos.movements as MemoryRepository<Movement>;
}

Future<void> typeAmount(WidgetTester tester, String keys) async {
  for (final key in keys.split('')) {
    await tester.tap(find.bySemanticsLabel(key == ',' ? 'Coma' : key));
    await tester.pump();
  }
}

void main() {
  testWidgets('el teclado escribe el importe con dos decimales como máximo', (tester) async {
    await pumpForm(tester);
    await typeAmount(tester, '42,189');
    expect(find.text('42,18 €'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Borrar'));
    await tester.pump();
    expect(find.text('42,1 €'), findsOneWidget);
  });

  testWidgets('sin descripción no guarda y abre Detalles con el error', (tester) async {
    final movements = await pumpForm(tester);
    await typeAmount(tester, '5');
    await tester.tap(find.text('Guardar gasto'));
    await tester.pumpAndSettle();
    expect(movements.items, isEmpty);
    expect(find.text('Añade una descripción.'), findsOneWidget);
  });

  testWidgets('guarda un gasto con importe, categoría y descripción', (tester) async {
    final movements = await pumpForm(tester);
    await typeAmount(tester, '12,5');
    await tester.tap(find.text('Detalles'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Compra');
    await tester.tap(find.text('Guardar gasto'));
    await tester.pumpAndSettle();

    final saved = movements.items.single;
    expect(saved.amountCents, 1250);
    expect(saved.description, 'Compra');
    expect(saved.categoryId, 'c1');
    expect(saved.type, MovementType.expense);
  });

  testWidgets('un traspaso crea dos movimientos enlazados entre las dos cuentas', (tester) async {
    final movements = await pumpForm(tester);
    await tester.tap(find.text('Traspaso'));
    await tester.pumpAndSettle();
    await typeAmount(tester, '30');
    await tester.tap(find.text('Guardar traspaso'));
    await tester.pumpAndSettle();

    expect(movements.items, hasLength(2));
    expect(movements.items.map((m) => m.transferId).toSet(), hasLength(1));
    expect(movements.items.map((m) => m.accountId).toSet(), {'a1', 'a2'});
  });

  testWidgets('con una sola cuenta no se ofrece el traspaso', (tester) async {
    await pumpForm(tester, accounts: 1);
    expect(find.text('Traspaso'), findsNothing);
  });
}
