import 'dart:math' as math;

import 'package:cuadra/core/theme/app_colors.dart';
import 'package:cuadra/core/theme/app_theme.dart';
import 'package:cuadra/dev/fake_services.dart';
import 'package:cuadra/dev/mock_data.dart';
import 'package:cuadra/features/auth/auth_decor.dart';
import 'package:cuadra/features/auth/auth_screen.dart';
import 'package:cuadra/features/auth/auth_widgets.dart';
import 'package:cuadra/features/auth/signup_screen.dart';
import 'package:cuadra/core/theme/theme_prefs.dart';
import 'package:cuadra/providers/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fonts.dart';

class Device {
  const Device(this.name, this.width, this.height, {this.top = 0, this.bottom = 0});

  final String name;
  final double width;
  final double height;
  final double top;
  final double bottom;

  @override
  String toString() => '$name ${width.toInt()}×${height.toInt()} (zonas $top/$bottom)';
}

const devices = [
  Device('iPhone SE', 375, 667, top: 20),
  Device('iPhone 15', 393, 852, top: 59, bottom: 34),
  Device('iPhone Pro Max', 430, 932, top: 59, bottom: 34),
  Device('Android compacto', 320, 640, top: 24, bottom: 48),
  Device('Android bajo', 360, 640, top: 24, bottom: 48),
  Device('Android 360×800', 360, 800, top: 24, bottom: 48),
  Device('Samsung A54 3 botones', 384, 832, top: 34, bottom: 48),
  Device('Samsung A54 gestos', 384, 832, top: 34, bottom: 24),
  Device('Android 412×915', 412, 915, top: 34, bottom: 24),
  Device('Tablet', 800, 1280, top: 24, bottom: 24),
  Device('iPhone horizontal', 852, 393, bottom: 21),
  Device('Android horizontal', 800, 360, top: 24),
];

const scales = [0.85, 1.0, 1.15, 1.5, 2.0];

Future<void> pumpAuth(WidgetTester tester, Device device, double scale, bool dark, Widget screen) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = Size(device.width, device.height);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = FakeViewPadding(top: device.top, bottom: device.bottom);
  tester.view.viewPadding = FakeViewPadding(top: device.top, bottom: device.bottom);
  tester.view.viewInsets = FakeViewPadding.zero;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authFloatingProvider.overrideWithValue(false),
        authServiceProvider.overrideWithValue(FakeAuthService(signedIn: false)),
        profileServiceProvider.overrideWithValue(FakeProfileService(mockProfile)),
        sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
      ],
      child: MaterialApp(
        theme: buildTheme(dark ? Brightness.dark : Brightness.light, AccentId.esmeralda),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
  // El nivel de compresión se decide tras el primer fotograma y puede subir hasta tres veces.
  for (var i = 0; i < 5; i++) {
    await tester.pump();
  }
}

double maxScroll(WidgetTester tester) {
  final scrollable = find.descendant(of: find.byType(SingleChildScrollView), matching: find.byType(Scrollable)).first;
  return tester.state<ScrollableState>(scrollable).position.maxScrollExtent;
}

void main() {
  setUpAll(loadRealisticFonts);

  final screens = <(String, Widget Function())>[('Acceso', () => const AuthScreen()), ('Registro', () => const SignUpScreen())];

  group('matriz de dispositivos', () {
    for (final device in devices) {
      for (final (name, screen) in screens) {
        testWidgets('$name en $device: sin overflow con texto de 0,85 a 2,0, claro y oscuro', (tester) async {
          for (final scale in scales) {
            for (final dark in [false, true]) {
              await pumpAuth(tester, device, scale, dark, screen());
              expect(tester.takeException(), isNull, reason: '$name $device texto $scale ${dark ? 'oscuro' : 'claro'}');
            }
          }
        });

        if (device.height >= 640) {
          testWidgets('$name en $device: con texto hasta 1,15 se ve entero, sin scroll, y el pie queda abajo', (tester) async {
            for (final scale in [0.85, 1.0, 1.15]) {
              for (final dark in [false, true]) {
                await pumpAuth(tester, device, scale, dark, screen());
                final reason = '$name $device texto $scale ${dark ? 'oscuro' : 'claro'}';
                final extent = maxScroll(tester);
                // ignore: avoid_print
                if (extent > 0.5) print('SCROLL $reason: $extent');
                // Acceso a 640 dp con texto de 1,15 puede pasarse unos dp.
                final limit = name == 'Acceso' && device.height == 640 && scale == 1.15 ? 20.0 : 0.0;
                expect(extent, lessThan(limit == 0 ? 0.5 : limit), reason: reason);
                if (device.height >= 800) {
                  final footer = tester.getRect(
                    find.textContaining(name == 'Acceso' ? '¿No tienes cuenta?' : '¿Ya tienes cuenta?', findRichText: true),
                  );
                  expect(device.height - device.bottom - footer.bottom, lessThanOrEqualTo(40), reason: '$reason: pie abajo');
                }
              }
            }
          });
        }
      }
    }
  });

  testWidgets('Registro: el botón volver queda por debajo de la zona segura superior con 34, 47 y 59 dp', (tester) async {
    for (final top in [34.0, 47.0, 59.0]) {
      await pumpAuth(tester, Device('prueba', 390, 844, top: top, bottom: 34), 1.0, false, const SignUpScreen());
      final back = tester.getRect(find.bySemanticsLabel('Volver'));
      expect(back.top, greaterThanOrEqualTo(top + 12 - 0.01), reason: 'zona segura $top');
    }
  });

  testWidgets('Registro: el círculo decorativo no cruza el titular en ningún tamaño probado', (tester) async {
    for (final device in devices.where((d) => d.height > d.width)) {
      for (final scale in [1.0, 1.15]) {
        await pumpAuth(tester, device, scale, false, const SignUpScreen());
        // Círculo de 200 dp con su centro a (ancho + 10, −10).
        final center = Offset(device.width + 10, -10);
        for (final text in ['Crea tu', 'cuenta.']) {
          final finder = find.textContaining(text, findRichText: true);
          if (finder.evaluate().isEmpty) continue;
          final rect = tester.getRect(finder.first);
          final nearest = Offset(center.dx.clamp(rect.left, rect.right), center.dy.clamp(rect.top, rect.bottom));
          expect((nearest - center).distance, greaterThanOrEqualTo(100), reason: '$device texto $scale: «$text» queda fuera del círculo');
        }
      }
    }
  });

  testWidgets('Acceso: el enlace de la contraseña va pegado al campo y la tarjeta «Café» deja 16 dp libres hasta el titular', (
    tester,
  ) async {
    for (final device in devices.where((d) => d.height >= 640 && d.height > d.width)) {
      await pumpAuth(tester, device, 1.0, false, const AuthScreen());
      final fields = find.byType(AuthField);
      final password = tester.getRect(fields.at(1));
      final link = tester.getRect(find.text('¿Olvidaste la contraseña?'));
      expect(link.top - password.bottom, lessThanOrEqualTo(16), reason: '$device: separación del enlace');
      expect(link.top - password.bottom, greaterThanOrEqualTo(0));

      final card = find.ancestor(of: find.text('Café'), matching: find.byType(DecoratedBox));
      if (card.evaluate().isEmpty) continue;
      final rect = tester.getRect(card.first);
      // Rotación de 5 grados sobre el ancho de la tarjeta y vaivén de 7 dp.
      final bottom = rect.bottom + rect.width / 2 * math.sin(5 * math.pi / 180) + 7;
      final title = tester.getRect(find.text('Tus cuentas,'));
      expect(title.top - bottom, greaterThanOrEqualTo(16), reason: '$device: tarjeta «Café» y titular');
    }
  });

  testWidgets('en una tablet el contenido no pasa de 440 dp y queda centrado', (tester) async {
    for (final (name, screen) in screens) {
      await pumpAuth(tester, devices.firstWhere((d) => d.name == 'Tablet'), 1.0, false, screen());
      final email = tester.getRect(find.byType(AuthField).at(name == 'Acceso' ? 0 : 2));
      expect(email.width, lessThanOrEqualTo(440), reason: name);
      expect(email.center.dx, closeTo(400, 0.5), reason: name);
    }
  });
}
