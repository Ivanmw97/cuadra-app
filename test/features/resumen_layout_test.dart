import 'package:cuadra/core/theme/app_colors.dart';
import 'package:cuadra/core/theme/app_theme.dart';
import 'package:cuadra/core/theme/theme_prefs.dart';
import 'package:cuadra/data/repositories/spaces_repository.dart';
import 'package:cuadra/dev/fake_services.dart';
import 'package:cuadra/dev/mock_data.dart';
import 'package:cuadra/core/ui/nav_metrics.dart';
import 'package:cuadra/core/ui/page.dart';
import 'package:cuadra/features/dashboard/dashboard_screen.dart';
import 'package:cuadra/features/transactions/movement_tile.dart';
import 'package:cuadra/core/charts/charts.dart';
import 'package:cuadra/features/shell/floating_nav.dart';
import 'package:cuadra/features/spaces/spaces_screen.dart';
import 'package:cuadra/features/more/more_screen.dart';
import 'package:cuadra/features/transactions/transactions_screen.dart';
import 'package:cuadra/providers/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fonts.dart';

typedef Case = (double width, double height, double scale);

// Tamaños del Samsung A54 (384×832, barra de estado 34, barra de navegación 48), un móvil alto y uno estrecho.
const cases = <Case>[(384, 832, 1.0), (384, 832, 1.3), (412, 915, 1.0), (412, 915, 1.3), (320, 640, 1.15)];

Future<List<String>> pumpWithNav(WidgetTester tester, Widget screen, Case size) async {
  final problems = <String>[];
  final original = FlutterError.onError;
  FlutterError.onError = (details) => problems.add(
    '${details.exceptionAsString().split('\n').first} @ ${details.toString().split('\n').where((l) => l.contains('file:///')).take(2).join(' ')}',
  );

  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = Size(size.$1, size.$2);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 34, bottom: 48);
  tester.view.viewPadding = const FakeViewPadding(top: 34, bottom: 48);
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
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(size.$3), disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: Stack(
            children: [
              Positioned.fill(child: NavPresence(child: screen)),
              FloatingBar(index: 0, onSelect: (_) {}),
              FloatingAddButton(onTap: () {}),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  FlutterError.onError = original;
  return problems;
}

// Último elemento de la lista: tiene que poder quedar por encima de la barra flotante al hacer scroll hasta el final.
Future<void> expectEndClearsNav(WidgetTester tester, Case size) async {
  final list = find.byType(ListView).first;
  await tester.drag(list, const Offset(0, -3000));
  await tester.pumpAndSettle();
  final scrollable = tester.state<ScrollableState>(find.descendant(of: list, matching: find.byType(Scrollable)).first);
  final remaining = scrollable.position.maxScrollExtent - scrollable.position.pixels;
  expect(remaining, lessThan(1), reason: 'se llegó al final de la lista');

  final lastBox = tester.renderObject<RenderBox>(find.descendant(of: list, matching: find.byType(Padding)).last);
  final bottom = lastBox.localToGlobal(Offset(0, lastBox.size.height)).dy;
  // El botón + sobresale 28 px de la barra (que está a 48 px del borde por la barra de navegación): 24 px de aire por encima.
  final plusTop = size.$2 - 48 - 28 - 64;
  expect(bottom, lessThanOrEqualTo(plusTop - 24), reason: 'el último bloque queda 24 dp por encima del botón +');
}

void main() {
  setUpAll(loadRealisticFonts);

  for (final size in cases) {
    testWidgets('Resumen a ${size.$1.toInt()}×${size.$2.toInt()} con fuente ${size.$3} y la barra flotante no desborda', (tester) async {
      final problems = await pumpWithNav(tester, const DashboardScreen(), size);
      expect(problems.where((p) => p.contains('overflowed')), isEmpty);
      await expectEndClearsNav(tester, size);
    });

    testWidgets('Movimientos a ${size.$1.toInt()}×${size.$2.toInt()} con fuente ${size.$3} y la barra flotante no desborda', (
      tester,
    ) async {
      final problems = await pumpWithNav(tester, const TransactionsScreen(), size);
      expect(problems.where((p) => p.contains('overflowed')), isEmpty);
      await expectEndClearsNav(tester, size);
    });

    testWidgets('Espacios a ${size.$1.toInt()}×${size.$2.toInt()} con fuente ${size.$3} y la barra flotante no desborda', (tester) async {
      final problems = await pumpWithNav(tester, const SpacesScreen(), size);
      expect(problems.where((p) => p.contains('overflowed')), isEmpty);
      await expectEndClearsNav(tester, size);
    });

    testWidgets('Más a ${size.$1.toInt()}×${size.$2.toInt()} con fuente ${size.$3} y la barra flotante no desborda', (tester) async {
      final problems = await pumpWithNav(tester, const MoreScreen(), size);
      expect(problems.where((p) => p.contains('overflowed')), isEmpty);
      await expectEndClearsNav(tester, size);
    });
  }

  testWidgets('Resumen: saldo, ingresos y gastos y tres movimientos caben sin desplazar en 384×832', (tester) async {
    const size = (384.0, 832.0, 1.0);
    final problems = await pumpWithNav(tester, const DashboardScreen(), size);
    expect(problems.where((p) => p.contains('overflowed')), isEmpty);

    final plusTop = size.$2 - 48 - 28 - 64;
    expect(find.byType(MovementTile), findsNWidgets(3));
    for (final finder in [
      find.text('Saldo disponible').first,
      find.text('Ingresos').first,
      find.text('Gastos').first,
      find.byType(MovementTile).last,
    ]) {
      expect(tester.getRect(finder).bottom, lessThanOrEqualTo(plusTop), reason: 'visible sin desplazar');
    }
  });

  testWidgets('Resumen: la curva va dentro del padding de 20 dp, con unos 56 dp de alto y sin cruzar texto', (tester) async {
    for (final size in cases) {
      final problems = await pumpWithNav(tester, const DashboardScreen(), size);
      expect(problems.where((p) => p.contains('overflowed')), isEmpty);
      final hero = tester.getRect(find.ancestor(of: find.byType(SeriesChart), matching: find.byType(Container)).first);
      final chart = tester.getRect(find.byType(SeriesChart));
      final line = tester.getRect(find.textContaining('este mes'));
      expect(chart.left, greaterThanOrEqualTo(hero.left + 20));
      expect(chart.right, lessThanOrEqualTo(hero.right - 20));
      expect(chart.bottom, lessThanOrEqualTo(hero.bottom - 20));
      expect(chart.top, greaterThanOrEqualTo(line.bottom), reason: 'no cruza el texto');
      expect(chart.height, inInclusiveRange(40, 56));
    }
  });

  testWidgets('las listas llevan un degradado inferior de 32 dp y márgenes de 24 dp', (tester) async {
    await pumpWithNav(tester, const DashboardScreen(), (384, 832, 1.0));
    final fade = tester.getRect(find.descendant(of: find.byType(BottomFade), matching: find.byType(DecoratedBox)).last);
    expect(fade.height, 32);
    expect(tester.getRect(find.text('Saldo disponible')).left, greaterThanOrEqualTo(24));
    expect(tester.getSize(find.byType(MovementTile).first).height, greaterThanOrEqualTo(60));
  });
}
