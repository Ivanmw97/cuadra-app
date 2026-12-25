import 'package:cuadra/core/theme/app_colors.dart';
import 'package:cuadra/core/theme/app_theme.dart';
import 'package:cuadra/core/theme/theme_prefs.dart';
import 'package:cuadra/core/ui/nav_metrics.dart';
import 'package:cuadra/data/repositories/memory_repository.dart';
import 'package:cuadra/data/repositories/repository.dart';
import 'package:cuadra/data/repositories/spaces_repository.dart';
import 'package:cuadra/data/services/profile_service.dart';
import 'package:cuadra/dev/fake_services.dart';
import 'package:cuadra/dev/mock_data.dart';
import 'package:cuadra/domain/models/debt.dart';
import 'package:cuadra/features/shell/floating_nav.dart';
import 'package:cuadra/providers/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Móvil con barra de estado de 34 dp y barra de navegación de 48 dp, como el Samsung A54.
class Phone {
  const Phone(this.width, this.height, {this.scale = 1.0});

  final double width;
  final double height;
  final double scale;

  @override
  String toString() => '${width.toInt()}×${height.toInt()}';
}

const samsung = Phone(384, 832);
const narrow = Phone(320, 640, scale: 1.15);

class Harness {
  Harness(this.repos, this.problems, this.router);

  final Repositories repos;
  final List<String> problems;
  final GoRouter router;

  String get firstCardDebtId => (repos.debts as MemoryRepository<Debt>).items.firstWhere((d) => d.isCard).id;
}

// Monta un widget con datos de demostración y los tamaños del teléfono. Con `withNav` se pinta también la barra flotante.
Future<Harness> pumpPhone(
  WidgetTester tester,
  Phone phone,
  Widget Function(BuildContext) home, {
  bool withNav = false,
  List<GoRoute> routes = const [],
  ThemeData? theme,
  List<Override> overrides = const [],
  ProfileService? profileService,
  Repositories? repositories,
  bool disableAnimations = true,
}) async {
  final problems = <String>[];
  final original = FlutterError.onError;
  FlutterError.onError = (details) => problems.add(details.exceptionAsString().split('\n').first);

  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = Size(phone.width, phone.height);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 34, bottom: 48);
  tester.view.viewPadding = const FakeViewPadding(top: 34, bottom: 48);
  addTearDown(tester.view.reset);

  final repos = repositories ?? buildMockRepositories();
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => withNav
            ? Scaffold(
                body: Stack(
                  children: [
                    Positioned.fill(child: NavPresence(child: home(context))),
                    FloatingBar(index: 0, onSelect: (_) {}),
                    FloatingAddButton(onTap: () {}),
                  ],
                ),
              )
            : home(context),
      ),
      ...routes,
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authServiceProvider.overrideWithValue(FakeAuthService()),
        profileServiceProvider.overrideWithValue(profileService ?? FakeProfileService(mockProfile)),
        repositoriesProvider.overrideWithValue(repos),
        spacesRepositoryProvider.overrideWithValue(buildMockSpaces() as SpacesRepository),
        sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
        ...overrides,
      ],
      child: MaterialApp.router(
        theme: theme ?? buildTheme(Brightness.light, AccentId.esmeralda),
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(phone.scale), disableAnimations: disableAnimations),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  FlutterError.onError = original;
  return Harness(repos, problems, router);
}

// Desplaza al final del contenido con scroll (pantalla u hoja). `from` fija dónde se agarra cuando el centro está tapado,
// como en el acceso, donde el panel verde cubre la parte de arriba.
Future<void> scrollToEnd(WidgetTester tester, {Offset? from}) async {
  for (var i = 0; i < 12; i++) {
    if (from != null) {
      await tester.dragFrom(from, const Offset(0, -2000));
    } else {
      final scrollables = find.byType(Scrollable).hitTestable();
      if (scrollables.evaluate().isEmpty) return;
      await tester.drag(scrollables.last, const Offset(0, -2000));
    }
    await tester.pumpAndSettle();
  }
}
