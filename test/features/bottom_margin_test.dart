import 'package:cuadra/core/ui/motion.dart';
import 'package:cuadra/data/repositories/memory_repository.dart';
import 'package:cuadra/domain/models/debt.dart';
import 'package:cuadra/domain/models/goal.dart';
import 'package:cuadra/domain/models/movement.dart';
import 'package:cuadra/features/accounts/account_card.dart';
import 'package:cuadra/features/accounts/account_form.dart';
import 'package:cuadra/features/accounts/accounts_screen.dart';
import 'package:cuadra/features/auth/auth_screen.dart';
import 'package:cuadra/features/auth/signup_screen.dart';
import 'package:cuadra/features/budgets/budgets_screen.dart';
import 'package:cuadra/features/dashboard/dashboard_screen.dart';
import 'package:cuadra/features/debts/debt_detail_screen.dart';
import 'package:cuadra/features/debts/debt_form.dart';
import 'package:cuadra/features/debts/debt_sheets.dart';
import 'package:cuadra/features/debts/debts_screen.dart';
import 'package:cuadra/features/goals/goal_form.dart';
import 'package:cuadra/features/goals/goals_screen.dart';
import 'package:cuadra/features/more/more_screen.dart';
import 'package:cuadra/features/profile/appearance_screen.dart';
import 'package:cuadra/features/profile/profile_screen.dart';
import 'package:cuadra/features/settings/categories_screen.dart';
import 'package:cuadra/features/spaces/space_detail_screen.dart';
import 'package:cuadra/features/spaces/spaces_screen.dart';
import 'package:cuadra/features/stats/stats_screen.dart';
import 'package:cuadra/features/transactions/movement_form.dart';
import 'package:cuadra/features/transactions/movement_tile.dart';
import 'package:cuadra/features/transactions/transactions_screen.dart';
import 'package:cuadra/dev/mock_data.dart';
import 'package:cuadra/core/ui/overlays.dart' show PillChip;
import 'package:cuadra/core/ui/page.dart' show RoundButton;
import 'package:cuadra/core/ui/widgets.dart';
import 'package:cuadra/features/transactions/scope_filter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fonts.dart';
import '../support/harness.dart';

const phones = [samsung, narrow];
const systemBar = 48.0;

// El último elemento tiene que poder verse y pulsarse con su margen: 16 dp sobre la barra del sistema (hojas y pantallas sin barra flotante)
// o 24 dp sobre el botón + (pantallas de pestaña con barra flotante).
Future<void> expectReachable(WidgetTester tester, Finder last, Phone phone, {required bool nav, String? reason}) async {
  expect(last, findsWidgets, reason: reason);
  final target = last.last;
  final rect = tester.getRect(target);
  final limit = nav ? phone.height - systemBar - navHeightPlus - 24 : phone.height - systemBar - 16;
  expect(rect.bottom, lessThanOrEqualTo(limit + 0.5), reason: '${reason ?? ''} el último elemento queda por encima del margen');
  expect(target.hitTestable(), findsOneWidget, reason: '${reason ?? ''} el último elemento se puede pulsar');
}

// Barra flotante (64) + lo que sobresale el botón + (28).
const navHeightPlus = 64.0 + 28.0;

typedef ScreenCase = (String, Widget Function(), Finder Function(), bool);

void main() {
  setUpAll(loadRealisticFonts);

  final screens = <ScreenCase>[
    ('Resumen', () => const DashboardScreen(), () => find.byType(AppCard), true),
    ('Movimientos', () => const TransactionsScreen(), () => find.byType(MovementTile), true),
    ('Espacios', () => const SpacesScreen(), () => find.byType(AppCard), true),
    ('Detalle de espacio', () => const SpaceDetailScreen(spaceId: 'viaje'), () => find.text('Marcar todo como pagado'), true),
    ('Más', () => const MoreScreen(), () => find.text('Cerrar sesión'), true),
    ('Cuentas', () => const AccountsScreen(), () => find.byType(AccountCard), true),
    ('Deudas', () => const DebtsScreen(), () => find.byType(Rise), true),
    ('Ahorros', () => const GoalsScreen(), () => find.text('Aportar'), true),
    ('Presupuestos', () => const BudgetsScreen(), () => find.byType(AppCard), true),
    ('Estadísticas', () => const StatsScreen(), () => find.byType(AppCard), true),
    ('Categorías', () => const CategoriesScreen(), () => find.byType(ListTile), true),
    ('Apariencia', () => const AppearanceScreen(), () => find.byType(AppCard), true),
    // Se abren en el navegador raíz, sin barra flotante: su botón inferior queda sobre la barra del sistema.
    ('Perfil', () => const ProfileScreen(), () => find.text('Guardar'), false),
    ('Detalle de deuda', () => const DebtDetailScreen(debtId: 'd-visa'), () => find.text('Registrar pago'), false),
    ('Acceso', () => const AuthScreen(), () => find.textContaining('No tienes cuenta', findRichText: true), false),
    ('Registro', () => const SignUpScreen(), () => find.textContaining('Ya tienes cuenta', findRichText: true), false),
  ];

  for (final phone in phones) {
    for (final (name, build, last, nav) in screens) {
      testWidgets('$name a $phone: el último elemento se ve y se pulsa con su margen', (tester) async {
        final h = await pumpPhone(tester, phone, (_) => build(), withNav: nav);
        expect(h.problems.where((p) => p.contains('overflowed')), isEmpty);
        // En Acceso y Registro el panel verde tapa el centro: se agarra el formulario por su parte baja.
        await scrollToEnd(tester, from: name == 'Acceso' || name == 'Registro' ? Offset(phone.width / 2, phone.height * 0.75) : null);
        await expectReachable(tester, last(), phone, nav: nav);
      });
    }
  }

  // Hojas: se abren con un disparador y su botón de abajo debe quedar sobre la barra del sistema.
  final debt = (buildMockRepositories().debts as MemoryRepository<Debt>).items.first;
  final movement = (buildMockRepositories().movements as MemoryRepository<Movement>).items.first;
  const goal = Goal(id: 'g', name: 'Viaje', targetCents: 100000, savedCents: 0);

  Widget opener(void Function(BuildContext) open) => Scaffold(
    body: Builder(
      builder: (context) => Center(
        child: ElevatedButton(onPressed: () => open(context), child: const Text('abrir')),
      ),
    ),
  );

  final sheets = <(String, Widget Function(), String Function(), Finder Function())>[
    ('Nueva cuenta', () => opener((c) => showAccountForm(c)), () => 'abrir', () => find.text('Guardar')),
    ('Traspasar dinero', () => opener(showTransferForm), () => 'abrir', () => find.text('Traspasar')),
    ('Nueva deuda', () => opener((c) => showDebtForm(c)), () => 'abrir', () => find.text('Guardar')),
    ('Registrar pago de deuda', () => opener((c) => showPaymentSheet(c, debt)), () => 'abrir', () => find.text('Registrar').last),
    ('Nueva meta', () => opener(showGoalForm), () => 'abrir', () => find.text('Guardar')),
    ('Aportar a una meta', () => opener((c) => showGoalMove(c, goal, deposit: true)), () => 'abrir', () => find.text('Aportar').last),
    ('Editar movimiento', () => opener((c) => showMovementForm(c, editing: movement)), () => 'abrir', () => find.text('Guardar cambios')),
  ];

  for (final phone in phones) {
    for (final (name, home, trigger, last) in sheets) {
      testWidgets('Hoja «$name» a $phone: el botón final queda sobre la barra del sistema', (tester) async {
        final h = await pumpPhone(tester, phone, (_) => home());
        await tester.tap(find.text(trigger()));
        await tester.pumpAndSettle();
        expect(h.problems.where((p) => p.contains('overflowed')), isEmpty);
        await scrollToEnd(tester);
        await expectReachable(tester, last(), phone, nav: false);
      });
    }

    // Hojas que se abren desde un botón de una pantalla.
    final fromScreens = <(String, Widget Function(), Finder Function(), Finder Function(), bool)>[
      ('Nueva categoría', () => const CategoriesScreen(), () => roundButton('Nueva categoría'), () => find.text('Guardar'), true),
      ('Nuevo presupuesto', () => const BudgetsScreen(), () => roundButton('Nuevo presupuesto'), () => find.text('Guardar'), true),
      ('Nuevo espacio', () => const SpacesScreen(), () => find.byTooltip('Nuevo espacio'), () => find.text('Crear espacio'), true),
      ('Invitaciones', () => const SpacesScreen(), () => find.text('1 invitación pendiente'), () => find.text('Rechazar').last, true),
      (
        'Añadir gasto compartido',
        () => const SpaceDetailScreen(spaceId: 'viaje'),
        () => find.text('Añadir gasto'),
        () => find.text('Guardar gasto'),
        true,
      ),
      (
        'Registrar pago compartido',
        () => const SpaceDetailScreen(spaceId: 'viaje'),
        () => find.text('Registrar pago'),
        () => find.text('Registrar pago').last,
        true,
      ),
      (
        'Marcar como pagado',
        () => const SpaceDetailScreen(spaceId: 'viaje'),
        () => find.text('Marcar todo como pagado'),
        () => find.text('Marcar como pagado'),
        true,
      ),
      (
        'Miembros',
        () => const SpaceDetailScreen(spaceId: 'viaje'),
        () => find.byTooltip('Miembros y ajustes'),
        () => find.text('Borrar espacio'),
        true,
      ),
      (
        'Filtros de movimientos',
        () => const TransactionsScreen(),
        () => find.byType(FilterButton),
        () => find.text('Quitar filtros'),
        true,
      ),
      ('Elegir mes', () => const DashboardScreen(), () => find.byType(MonthChipFinder.type).last, () => find.byType(ListTile), true),
    ];
    for (final (name, home, open, last, nav) in fromScreens) {
      testWidgets('Hoja «$name» a $phone: el último elemento se ve y se pulsa con su margen', (tester) async {
        final h = await pumpPhone(tester, phone, (_) => home(), withNav: nav);
        await tester.scrollUntilVisible(open(), 300, scrollable: find.byType(Scrollable).first);
        await tester.tap(open().first);
        await tester.pumpAndSettle();
        expect(h.problems.where((p) => p.contains('overflowed')), isEmpty);
        await scrollToEnd(tester);
        await expectReachable(tester, last(), phone, nav: false);
      });
    }
  }
}

Finder roundButton(String tooltip) => find.byWidgetPredicate((w) => w is RoundButton && w.tooltip == tooltip);

class MonthChipFinder {
  static Type get type => PillChip;
}
