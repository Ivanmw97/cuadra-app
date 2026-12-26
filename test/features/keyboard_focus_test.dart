import 'package:cuadra/data/repositories/memory_repository.dart';
import 'package:cuadra/domain/models/debt.dart';
import 'package:cuadra/domain/models/goal.dart';
import 'package:cuadra/features/accounts/account_form.dart';
import 'package:cuadra/features/auth/auth_decor.dart';
import 'package:cuadra/features/auth/auth_screen.dart';
import 'package:cuadra/features/auth/signup_screen.dart';
import 'package:cuadra/features/budgets/budgets_screen.dart';
import 'package:cuadra/features/debts/debt_form.dart';
import 'package:cuadra/features/debts/debt_sheets.dart';
import 'package:cuadra/features/goals/goal_form.dart';
import 'package:cuadra/features/profile/profile_screen.dart';
import 'package:cuadra/features/settings/categories_screen.dart';
import 'package:cuadra/domain/models/movement.dart';
import 'package:cuadra/features/shell/new_movement_sheet.dart';
import 'package:cuadra/features/spaces/spaces_screen.dart';
import 'package:cuadra/dev/mock_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fonts.dart';
import '../support/harness.dart';

Widget opener(BuildContext context) => Scaffold(
  body: Center(
    child: ElevatedButton(onPressed: () => showMovementSheet(context), child: const Text('abrir')),
  ),
);

// El teclado del sistema aparece animado: el alto ocupado sube por pasos mientras el campo tiene que seguir enfocado.
Future<void> animateKeyboard(WidgetTester tester, {required double from, required double to}) async {
  for (var i = 1; i <= 6; i++) {
    tester.view.viewInsets = FakeViewPadding(bottom: from + (to - from) * i / 6);
    await tester.pump(const Duration(milliseconds: 40));
  }
  await tester.pumpAndSettle();
}

void expectFocused(WidgetTester tester, Finder field, String reason) {
  final editable = tester.widget<EditableText>(find.descendant(of: field, matching: find.byType(EditableText)));
  expect(editable.focusNode.hasFocus, isTrue, reason: '$reason: el campo perdió el foco');
  expect(tester.testTextInput.isVisible, isTrue, reason: '$reason: el teclado se cerró');
}

void main() {
  setUpAll(loadRealisticFonts);

  for (final phone in [const Phone(384, 832), const Phone(320, 640, scale: 1.15)]) {
    testWidgets('en la hoja de movimiento el campo conserva el foco y el texto mientras el teclado se abre y se cierra a $phone', (
      tester,
    ) async {
      final h = await pumpPhone(tester, phone, opener, disableAnimations: false);
      addTearDown(tester.view.resetViewInsets);
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();

      final field = find.byType(TextField);
      expect(field, findsOneWidget);
      await tester.tap(field);
      await tester.showKeyboard(field);
      await tester.pump();
      expectFocused(tester, field, 'al tocar');

      await animateKeyboard(tester, from: 0, to: 300);
      expectFocused(tester, field, 'con el teclado abierto');

      await tester.enterText(field, 'Cena con amigos');
      await tester.pump();
      expect(tester.widget<TextField>(field).controller!.text, 'Cena con amigos');
      expectFocused(tester, field, 'tras escribir');

      await animateKeyboard(tester, from: 300, to: 0);
      expect(tester.widget<TextField>(field).controller!.text, 'Cena con amigos', reason: 'el texto no se pierde al cerrar');

      await tester.showKeyboard(field);
      await animateKeyboard(tester, from: 0, to: 300);
      expectFocused(tester, field, 'al volver a abrirlo');
      expect(tester.widget<TextField>(field).controller!.text, 'Cena con amigos');
      expect(h.problems, isEmpty);
    });
  }

  // Auditoría de todos los campos de texto: cada uno tiene que aguantar la animación del teclado sin perder el foco ni el texto.
  final debt = (buildMockRepositories().debts as MemoryRepository<Debt>).items.first;
  const goal = Goal(id: 'g', name: 'Viaje', targetCents: 100000, savedCents: 0);
  Widget opener2(void Function(BuildContext) open) => Scaffold(
    body: Builder(
      builder: (context) => Center(
        child: ElevatedButton(onPressed: () => open(context), child: const Text('abrir')),
      ),
    ),
  );
  final cases = <(String, Widget Function(), Finder Function()?)>[
    ('Nueva cuenta', () => opener2((c) => showAccountForm(c)), () => find.text('abrir')),
    ('Traspasar dinero', () => opener2(showTransferForm), () => find.text('abrir')),
    ('Nueva deuda', () => opener2((c) => showDebtForm(c)), () => find.text('abrir')),
    ('Pago de deuda', () => opener2((c) => showPaymentSheet(c, debt)), () => find.text('abrir')),
    ('Nueva meta', () => opener2(showGoalForm), () => find.text('abrir')),
    ('Aportar a una meta', () => opener2((c) => showGoalMove(c, goal, deposit: true)), () => find.text('abrir')),
    ('Nueva categoría', () => const CategoriesScreen(), () => roundButton('Nueva categoría')),
    ('Nuevo presupuesto', () => const BudgetsScreen(), () => roundButton('Nuevo presupuesto')),
    ('Nuevo espacio', () => const SpacesScreen(), () => find.byTooltip('Nuevo espacio')),
    ('Editar perfil', () => const ProfileScreen(), null),
    ('Acceso', () => const AuthScreen(), null),
    ('Registro', () => const SignUpScreen(), null),
  ];
  for (final (name, build, trigger) in cases) {
    testWidgets('«$name»: todos sus campos conservan foco y texto con el teclado animado', (tester) async {
      // Las tarjetas flotantes del acceso animan en bucle y no dejarían asentarse la pantalla.
      final h = await pumpPhone(
        tester,
        const Phone(384, 832),
        (_) => build(),
        disableAnimations: false,
        overrides: [authFloatingProvider.overrideWithValue(false)],
      );
      addTearDown(tester.view.resetViewInsets);
      if (trigger != null) {
        await tester.tap(trigger().first);
        await tester.pumpAndSettle();
      }
      final count = find.byType(TextField).evaluate().length;
      expect(count, greaterThan(0), reason: 'hay campos que auditar');
      for (var i = 0; i < count; i++) {
        final field = find.byType(TextField).at(i);
        await tester.ensureVisible(field);
        await tester.pumpAndSettle();
        await tester.tap(field, warnIfMissed: false);
        await tester.showKeyboard(field);
        await tester.pump();
        await animateKeyboard(tester, from: 0, to: 300);
        final again = find.byType(TextField).at(i);
        expectFocused(tester, again, 'campo $i con el teclado abierto');
        await tester.enterText(again, 'x$i');
        await tester.pump();
        expect(tester.widget<TextField>(find.byType(TextField).at(i)).controller!.text, 'x$i');
        expectFocused(tester, find.byType(TextField).at(i), 'campo $i tras escribir');
        await animateKeyboard(tester, from: 300, to: 0);
        tester.testTextInput.hide();
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
      }
      expect(h.problems.where((p) => p.contains('overflowed')), isEmpty);
    });
  }

  for (final phone in [const Phone(384, 832), const Phone(320, 640, scale: 1.15)]) {
    testWidgets('el buscador de Movimientos conserva el foco y el texto con el teclado animado a $phone', (tester) async {
      await pumpApp(tester, phone);
      addTearDown(tester.view.resetViewInsets);
      await tester.tap(find.byKey(const Key('nav-tab-1')));
      await tester.pumpAndSettle();
      await tester.tap(roundButton('Buscar'));
      await tester.pumpAndSettle();
      final field = find.byType(TextField);
      await tester.showKeyboard(field);
      await animateKeyboard(tester, from: 0, to: 300);
      expectFocused(tester, field, 'al abrir el teclado');
      await tester.enterText(field, 'caf');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, 'caf');
      expectFocused(tester, field, 'tras buscar');
      await animateKeyboard(tester, from: 300, to: 0);
      expect(tester.widget<TextField>(field).controller!.text, 'caf');
      await tester.showKeyboard(field);
      await animateKeyboard(tester, from: 0, to: 300);
      expectFocused(tester, field, 'al reabrir');
    });
  }

  // Minimizar el teclado del sistema deja el campo con foco: la zona del teclado numérico tiene que volver, con sus teclas pulsables.
  for (final phone in [const Phone(384, 832), const Phone(320, 640, scale: 1.15)]) {
    for (final editing in [false, true]) {
      testWidgets('al ocultar el teclado del sistema vuelve el numérico, ${editing ? 'en edición' : 'en alta'} a $phone', (tester) async {
        final movement = (buildMockRepositories().movements as MemoryRepository<Movement>).items.first;
        await pumpPhone(
          tester,
          phone,
          (_) => opener2((c) => showMovementSheet(c, editing: editing ? movement : null)),
          disableAnimations: false,
        );
        addTearDown(tester.view.resetViewInsets);
        await tester.tap(find.text('abrir'));
        await tester.pumpAndSettle();

        Finder key(String label) => find.bySemanticsLabel(label);
        expect(key('5').hitTestable(), findsOneWidget, reason: 'con la hoja recién abierta hay teclado numérico');

        final field = find.byType(TextField);
        await tester.tap(field);
        await tester.showKeyboard(field);
        await animateKeyboard(tester, from: 0, to: 300);
        await tester.enterText(field, 'Cena');
        await tester.pump();
        expect(key('5'), findsNothing, reason: 'con el teclado del sistema el numérico se aparta');

        await animateKeyboard(tester, from: 300, to: 0);
        expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isFalse, reason: 'se quitó el foco');
        expect(tester.widget<TextField>(field).controller!.text, 'Cena');
        for (final label in ['1', '5', '0', 'Coma']) {
          expect(key(label), findsOneWidget, reason: 'tecla $label presente');
          // En edición a pantalla baja el cuerpo se desplaza: la tecla se alcanza sin quedar tapada por Guardar.
          await tester.ensureVisible(key(label));
          await tester.pump();
          expect(key(label).hitTestable(), findsOneWidget, reason: 'tecla $label pulsable sin teclado del sistema');
          expect(tester.getRect(key(label)).height, greaterThanOrEqualTo(30), reason: 'la zona no está vacía');
        }

        await tester.tap(field);
        await tester.showKeyboard(field);
        await animateKeyboard(tester, from: 0, to: 300);
        expectFocused(tester, field, 'al volver a tocar');
        expect(key('5'), findsNothing, reason: 'el numérico se retira otra vez');
        expect(tester.widget<TextField>(field).controller!.text, 'Cena');
      });
    }
  }

  for (final phone in [const Phone(384, 832), const Phone(320, 640, scale: 1.15)]) {
    for (final editing in [false, true]) {
      testWidgets('tocar el importe con el teclado de texto abierto vuelve al numérico, ${editing ? 'en edición' : 'en alta'} a $phone', (
        tester,
      ) async {
        final movement = (buildMockRepositories().movements as MemoryRepository<Movement>).items.first;
        await pumpPhone(
          tester,
          phone,
          (_) => opener2((c) => showMovementSheet(c, editing: editing ? movement : null)),
          disableAnimations: false,
        );
        addTearDown(tester.view.resetViewInsets);
        await tester.tap(find.text('abrir'));
        await tester.pumpAndSettle();

        final field = find.byType(TextField);
        await tester.tap(field);
        await tester.showKeyboard(field);
        await animateKeyboard(tester, from: 0, to: 300);
        await tester.enterText(field, 'Cena');
        await tester.pump();
        expect(find.bySemanticsLabel('5'), findsNothing);

        // Con el teclado abierto en pantallas bajas el cuerpo se ha desplazado hasta la descripción: se sube hasta ver el importe.
        await tester.ensureVisible(find.textContaining('€').first);
        await tester.pump();
        await tester.tap(find.textContaining('€').first);
        await tester.pump();
        expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isFalse, reason: 'la descripción pierde el foco');
        expect(tester.testTextInput.isVisible, isFalse, reason: 'el teclado del sistema se cierra');
        await animateKeyboard(tester, from: 300, to: 0);
        expect(tester.widget<TextField>(field).controller!.text, 'Cena');
        for (final label in ['1', '5', '0', 'Coma']) {
          await tester.ensureVisible(find.bySemanticsLabel(label));
          await tester.pump();
          expect(find.bySemanticsLabel(label).hitTestable(), findsOneWidget, reason: 'tecla $label pulsable');
        }
        String amount() => tester.widget<Text>(find.textContaining('€').first).data!;
        final before = amount();
        // Borrar y luego un dígito: cambia el importe tanto en alta como en edición (con dos decimales ya escritos, un dígito solo se rechaza).
        for (final key in [find.byIcon(Icons.backspace_outlined), find.bySemanticsLabel('5')]) {
          await tester.ensureVisible(key);
          await tester.pump();
          await tester.tap(key);
          await tester.pump();
        }
        expect(amount(), isNot(before), reason: 'las teclas escriben el importe');
      });
    }
  }

  testWidgets('atrás con el teclado abierto cierra la hoja sin errores', (tester) async {
    final h = await pumpPhone(tester, const Phone(384, 832), (_) => opener2((c) => showMovementSheet(c)), disableAnimations: false);
    addTearDown(tester.view.resetViewInsets);
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    final field = find.byType(TextField);
    await tester.tap(field);
    await tester.showKeyboard(field);
    await animateKeyboard(tester, from: 0, to: 300);
    await tester.enterText(field, 'Cena');
    await tester.pump();

    await tester.binding.handlePopRoute();
    await animateKeyboard(tester, from: 300, to: 0);
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsNothing, reason: 'la hoja se cerró');
    expect(find.text('abrir'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(h.problems, isEmpty);
  });
}
