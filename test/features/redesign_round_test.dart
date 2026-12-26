import 'package:cuadra/core/format/dates.dart';
import 'package:cuadra/core/format/money.dart';
import 'package:cuadra/core/theme/theme_prefs.dart';
import 'package:cuadra/core/ui/overlays.dart' show PillChip;
import 'package:cuadra/core/ui/page.dart';
import 'package:cuadra/core/ui/profile_avatar.dart' show MyAvatar;
import 'package:cuadra/core/ui/widgets.dart';
import 'package:cuadra/dev/fake_services.dart';
import 'package:cuadra/features/accounts/account_card.dart';
import 'package:cuadra/features/accounts/accounts_screen.dart';
import 'package:cuadra/features/dashboard/dashboard_screen.dart';
import 'package:cuadra/features/more/more_screen.dart';
import 'package:cuadra/features/profile/profile_screen.dart';
import 'package:cuadra/providers/providers.dart';
import 'package:cuadra/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fonts.dart';
import '../support/harness.dart';

ProviderContainer containerOf(WidgetTester tester) => ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

class _FailingProfileService extends FakeProfileService {
  _FailingProfileService() : super(const {});

  @override
  Future<void> save(String userId, Map<String, Object?> patch) => throw StateError('sin conexión');
}

// Como en la app: el perfil ya está cargado porque Resumen lo escucha (la foto y el nombre).
Widget openProfile(BuildContext context) => Scaffold(
  body: Consumer(
    builder: (context, ref, _) {
      ref.watch(profileProvider);
      return Center(
        child: ElevatedButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen())),
          child: const Text('abrir'),
        ),
      );
    },
  ),
);

bool saveEnabled(WidgetTester tester) => tester.widget<AppButton>(find.widgetWithText(AppButton, 'Guardar')).onPressed != null;

void main() {
  setUpAll(loadRealisticFonts);

  group('editar perfil', () {
    testWidgets('Guardar está desactivado sin cambios y se activa al cambiar algo', (tester) async {
      await pumpPhone(tester, samsung, openProfile);
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(saveEnabled(tester), isFalse);

      await tester.enterText(find.byType(TextField).first, 'Nuevo alias');
      await tester.pump();
      expect(saveEnabled(tester), isTrue);

      await tester.enterText(find.byType(TextField).first, 'Dani');
      await tester.pump();
      expect(saveEnabled(tester), isFalse, reason: 'volver al valor original lo desactiva otra vez');
    });

    testWidgets('al guardar se escribe el perfil, se confirma y se vuelve atrás', (tester) async {
      await pumpPhone(tester, samsung, openProfile);
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Nuevo alias');
      await tester.pump();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.text('Perfil guardado'), findsOneWidget);
      expect(find.byType(ProfileScreen), findsNothing);
      final profile = containerOf(tester).read(profileProvider).value;
      expect(profile?.alias, 'Nuevo alias');
    });

    testWidgets('si falla el guardado muestra el error y no cierra la pantalla', (tester) async {
      await pumpPhone(tester, samsung, openProfile, profileService: _FailingProfileService());
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Otro');
      await tester.pump();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('Perfil guardado'), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(saveEnabled(tester), isTrue, reason: 'se puede reintentar');
    });

    testWidgets('sin barra flotante no hay franja de fundido sobre el contenido; con ella, un fundido de 32 dp pegado a la barra', (
      tester,
    ) async {
      await pumpPhone(tester, samsung, openProfile);
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      final fadeFinder = find.byWidgetPredicate((w) => w is IgnorePointer && w.child is DecoratedBox);
      expect(find.descendant(of: find.byType(BottomFade), matching: fadeFinder), findsNothing);
      await tester.tap(find.byWidgetPredicate((w) => w is RoundButton && w.tooltip == 'Volver'));
      await tester.pumpAndSettle();

      await pumpPhone(tester, samsung, (_) => const DashboardScreen(), withNav: true);
      final fade = find.descendant(
        of: find.byType(BottomFade),
        matching: find.byWidgetPredicate((w) => w is IgnorePointer && w.child is DecoratedBox),
      );
      final rect = tester.getRect(fade.last);
      expect(rect.height, 32);
      expect(rect.bottom, samsung.height - 48 - 64, reason: 'termina donde empieza la barra');
    });
  });

  group('cuentas apiladas', () {
    test('el movimiento del mes y el último apunte salen en una línea corta', () {
      final today0 = today();
      final a = AccountActivity(income: 215000, expense: 42050, lastDescription: 'Café', lastDate: today0);
      expect(a.monthLine, '${formatSigned(215000)} · −${formatMoney(42050)} este mes');
      expect(a.lastLine, 'Último: Café · hoy');
      expect(AccountActivity(lastDescription: 'Luz', lastDate: addDays(today0, -1)).lastLine, 'Último: Luz · ayer');
      expect(AccountActivity(lastDescription: 'Luz', lastDate: '2026-03-21').lastLine, 'Último: Luz · 21 mar');
      expect(const AccountActivity().lastLine, isNull);
      expect(const AccountActivity().monthLine, '${formatMoney(0)} · −${formatMoney(0)} este mes');
    });

    testWidgets('cada tarjeta, también las que quedan tapadas, enseña lo del mes y el último movimiento', (tester) async {
      await pumpPhone(tester, samsung, (_) => const AccountsScreen(), withNav: true);
      final cards = find.byType(AccountCard);
      expect(cards, findsAtLeastNWidgets(2));
      expect(find.textContaining('este mes'), findsNWidgets(cards.evaluate().length));
      expect(find.textContaining('Último:'), findsAtLeastNWidgets(1));
    });
  });

  group('Más', () {
    testWidgets('grupos y filas de la nueva organización, sin Ajustes ni Contacto', (tester) async {
      PackageInfo.setMockInitialValues(appName: 'Cuadra', packageName: 'es.cuadra', version: '1.2.3', buildNumber: '4', buildSignature: '');
      await pumpPhone(tester, samsung, (_) => const MoreScreen(), withNav: true);
      await scrollToEnd(tester);
      for (final text in [
        'Dinero',
        'Cuentas',
        'Deudas',
        'Ahorros',
        'Presupuestos',
        'Estadísticas',
        'Categorías',
        'Preferencias',
        'Apariencia',
        'App',
        'Acerca de Cuadra',
        'Versión 1.2.3',
        'Cerrar sesión',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.text('Ajustes'), findsNothing);
      expect(find.textContaining('Contacto'), findsNothing);
    });

    testWidgets('Cerrar sesión cierra la sesión', (tester) async {
      await pumpPhone(tester, samsung, (_) => const MoreScreen(), withNav: true);
      await scrollToEnd(tester);
      expect(containerOf(tester).read(authStateProvider).value, isNotNull);
      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();
      expect(containerOf(tester).read(authStateProvider).value, isNull);
    });

    test('no queda ninguna ruta de Ajustes', () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(FakeAuthService()),
          profileServiceProvider.overrideWithValue(FakeProfileService(const {})),
          sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
        ],
      );
      addTearDown(container.dispose);
      final paths = <String>[];
      void walk(Iterable<RouteBase> routes, String prefix) {
        for (final route in routes) {
          if (route is GoRoute) {
            paths.add('$prefix${route.path}');
            walk(route.routes, '$prefix${route.path}/');
          } else if (route is StatefulShellRoute) {
            for (final branch in route.branches) {
              walk(branch.routes, prefix);
            }
          }
        }
      }

      walk(container.read(routerProvider).configuration.routes, '');
      expect(paths.where((p) => p.contains('settings')), isEmpty);
      expect(paths, contains('/more/categories'));
      expect(paths, contains('/profile'));
    });
  });

  group('cabecera de Resumen', () {
    testWidgets('foto y nombre llevan al perfil', (tester) async {
      await pumpPhone(
        tester,
        samsung,
        (_) => const DashboardScreen(),
        withNav: true,
        routes: [
          GoRoute(
            path: '/profile',
            builder: (_, _) => const Scaffold(body: Text('PERFIL')),
          ),
        ],
      );
      await tester.tap(find.text('Dani'));
      await tester.pumpAndSettle();
      expect(find.text('PERFIL'), findsOneWidget);
    });

    testWidgets('debajo, en su fila, cuenta a la izquierda y mes a la derecha, del mismo alto y sin ocupar todo el ancho', (tester) async {
      await pumpPhone(tester, samsung, (_) => const DashboardScreen(), withNav: true);
      final chips = find.byType(PillChip);
      expect(chips, findsNWidgets(2));
      final account = tester.getRect(chips.at(0));
      final month = tester.getRect(chips.at(1));
      expect(account.height, month.height);
      expect(account.top, month.top);
      expect(account.left, 24);
      expect(month.right, samsung.width - 24);
      expect(account.width + month.width, lessThan(samsung.width - 48));
      expect(account.top, greaterThan(tester.getRect(find.byType(MyAvatar)).bottom));
    });
  });
}
