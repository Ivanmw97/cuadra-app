import 'package:cuadra/core/theme/app_colors.dart';
import 'package:cuadra/core/theme/app_theme.dart';
import 'package:cuadra/core/theme/theme_prefs.dart';
import 'package:cuadra/data/repositories/spaces_repository.dart';
import 'package:cuadra/dev/fake_services.dart';
import 'package:cuadra/dev/mock_data.dart';
import 'package:cuadra/features/accounts/accounts_screen.dart';
import 'package:cuadra/features/budgets/budgets_screen.dart';
import 'package:cuadra/features/dashboard/dashboard_screen.dart';
import 'package:cuadra/features/debts/debts_screen.dart';
import 'package:cuadra/features/goals/goals_screen.dart';
import 'package:cuadra/features/more/more_screen.dart';
import 'package:cuadra/features/stats/stats_screen.dart';
import 'package:cuadra/features/spaces/space_detail_screen.dart';
import 'package:cuadra/features/spaces/spaces_screen.dart';
import 'package:cuadra/features/transactions/transactions_screen.dart';
import 'package:cuadra/providers/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> pump(WidgetTester tester, Widget screen, {double width = 320}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authServiceProvider.overrideWithValue(FakeAuthService()),
        profileServiceProvider.overrideWithValue(FakeProfileService(mockProfile)),
        repositoriesProvider.overrideWithValue(buildMockRepositories()),
        spacesRepositoryProvider.overrideWithValue(buildMockSpaces() as SpacesRepository),
        sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
      ],
      child: MaterialApp(
        theme: buildTheme(Brightness.light, AccentId.esmeralda),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.15), disableAnimations: true),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

// Los tests usan una fuente cuadrada y más ancha que la real, por eso el ancho es holgado: sirven para detectar fallos de estructura, no de ajuste fino.
void main() {
  testWidgets('Resumen con la demostración se construye sin desbordar', (tester) async {
    await pump(tester, const DashboardScreen());
    expect(tester.takeException(), isNull);
    expect(find.text('Saldo disponible'), findsOneWidget);
    expect(find.text('Ingresos'), findsOneWidget);
    // La tarjeta de espacios queda bajo los movimientos: se llega a ella desplazando.
    await tester.scrollUntilVisible(find.textContaining('espacio'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('espacio'), findsWidgets);
  });

  testWidgets('Movimientos filtra por ámbito y agrupa por día', (tester) async {
    await pump(tester, const TransactionsScreen());
    expect(tester.takeException(), isNull);
    expect(find.text('Hoy'), findsWidgets);
    await tester.ensureVisible(find.text('Espacios'));
    await tester.tap(find.text('Espacios'));
    await tester.pumpAndSettle();
    expect(find.text('Nada con estos filtros'), findsOneWidget);
    await tester.ensureVisible(find.text('Míos'));
    await tester.tap(find.text('Míos'));
    await tester.pumpAndSettle();
    expect(find.text('Nada con estos filtros'), findsNothing);
  });

  testWidgets('Espacios se construye sin desbordar', (tester) async {
    await pump(tester, const SpacesScreen());
    expect(tester.takeException(), isNull);
    expect(find.text('Viaje a Dublín'), findsOneWidget);
    expect(find.text('1 invitación pendiente'), findsOneWidget);
  });

  testWidgets('el detalle de un espacio se construye sin desbordar', (tester) async {
    await pump(tester, const SpaceDetailScreen(spaceId: 'viaje'));
    expect(tester.takeException(), isNull);
    expect(find.text('Tu balance'), findsOneWidget);
    expect(find.text('Hotel'), findsOneWidget);
  });

  final screens = <String, (Widget, String)>{
    'Más': (const MoreScreen(), 'Preferencias'),
    'Cuentas': (const AccountsScreen(), 'Total en cuentas'),
    'Deudas': (const DebtsScreen(), 'Pendiente en total'),
    'Ahorros': (const GoalsScreen(), 'Ahorros'),
    'Presupuestos': (const BudgetsScreen(), 'Presupuestos'),
    'Estadísticas': (const StatsScreen(), 'Estadísticas'),
  };
  for (final entry in screens.entries) {
    testWidgets('${entry.key} se construye sin desbordar con la demostración en 320 px y fuente grande', (tester) async {
      await pump(tester, entry.value.$1);
      expect(tester.takeException(), isNull);
      expect(find.text(entry.value.$2), findsWidgets);
    });
  }
}
