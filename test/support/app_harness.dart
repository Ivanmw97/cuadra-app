import 'package:cuadra/app.dart';
import 'package:cuadra/core/theme/theme_prefs.dart';
import 'package:cuadra/core/ui/page.dart' show RoundButton;
import 'package:cuadra/data/repositories/spaces_repository.dart';
import 'package:cuadra/dev/fake_services.dart';
import 'package:cuadra/dev/mock_data.dart';
import 'package:cuadra/providers/providers.dart';
import 'package:cuadra/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'harness.dart';

const navKeys = [Key('nav-bar'), Key('nav-tab-0'), Key('nav-tab-1'), Key('nav-tab-2'), Key('nav-tab-3'), Key('nav-add')];

// La aplicación entera, con sesión y datos de demostración: su router y su shell reales, para que lo que se abre dentro o fuera del shell
// se comporte como en el móvil.
Future<void> pumpApp(WidgetTester tester, Phone phone, {bool dark = false}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = Size(phone.width, phone.height);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 34, bottom: 48);
  tester.view.viewPadding = const FakeViewPadding(top: 34, bottom: 48);
  tester.platformDispatcher.textScaleFactorTestValue = phone.scale;
  tester.platformDispatcher.platformBrightnessTestValue = dark ? Brightness.dark : Brightness.light;
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authServiceProvider.overrideWithValue(FakeAuthService()),
        profileServiceProvider.overrideWithValue(FakeProfileService(mockProfile)),
        repositoriesProvider.overrideWithValue(buildMockRepositories()),
        spacesRepositoryProvider.overrideWithValue(buildMockSpaces() as SpacesRepository),
        sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
      ],
      child: const CuadraApp(),
    ),
  );
  await tester.pumpAndSettle();
}

String location(WidgetTester tester) {
  final container = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
  return container.read(routerProvider).routeInformationProvider.value.uri.path;
}

Finder roundButton(String tooltip) => find.byWidgetPredicate((w) => w is RoundButton && w.tooltip == tooltip);

// Pulsa algo que puede estar fuera de pantalla o bajo la barra flotante: desplaza hasta que se pueda pulsar.
Future<void> tapReachable(WidgetTester tester, Finder finder) async {
  Future<bool> ready() async {
    await tester.pump();
    return finder.hitTestable().evaluate().isNotEmpty;
  }

  for (final direction in [-1.0, 1.0]) {
    for (var i = 0; i < 14 && !await ready(); i++) {
      final scrollables = find.byType(Scrollable).hitTestable();
      if (scrollables.evaluate().isEmpty) break;
      await tester.drag(scrollables.first, Offset(0, direction * 220));
      await tester.pumpAndSettle();
    }
    if (await ready()) break;
  }
  expect(finder.hitTestable(), findsWidgets, reason: 'se puede llegar a pulsar $finder');
  await tester.tap(finder.hitTestable().first);
  await tester.pumpAndSettle();
}

Future<void> goBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}
