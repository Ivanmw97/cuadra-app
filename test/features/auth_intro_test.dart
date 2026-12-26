import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cuadra/app.dart';
import 'package:cuadra/core/theme/theme_prefs.dart';
import 'package:cuadra/data/repositories/spaces_repository.dart';
import 'package:cuadra/dev/fake_services.dart';
import 'package:cuadra/dev/mock_data.dart';
import 'package:cuadra/features/auth/auth_decor.dart';
import 'package:cuadra/features/auth/auth_intro.dart';
import 'package:cuadra/features/auth/auth_intro_policy.dart';
import 'package:cuadra/features/auth/auth_screen.dart';
import 'package:cuadra/providers/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/fonts.dart';

final _boundary = GlobalKey();

Future<void> pumpIntro(WidgetTester tester, {bool signedIn = false, bool reduceMotion = false, bool floating = false}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(384, 832);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 34, bottom: 24);
  tester.view.viewPadding = const FakeViewPadding(top: 34, bottom: 24);
  tester.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: reduceMotion);
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  });
  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundary,
      child: ProviderScope(
        overrides: [
          if (!floating) authFloatingProvider.overrideWithValue(false),
          authServiceProvider.overrideWithValue(FakeAuthService(signedIn: signedIn)),
          profileServiceProvider.overrideWithValue(FakeProfileService(mockProfile)),
          repositoriesProvider.overrideWithValue(buildMockRepositories()),
          spacesRepositoryProvider.overrideWithValue(buildMockSpaces() as SpacesRepository),
          sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
        ],
        child: const CuadraApp(),
      ),
    ),
  );
}

Future<Uint8List> capture(WidgetTester tester) async {
  final object = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundary));
  return (await tester.runAsync(() async {
    final image = await object.toImage();
    return (await image.toByteData())!.buffer.asUint8List();
  }))!;
}

Future<void> advance(WidgetTester tester, int milliseconds) async {
  for (var done = 0; done < milliseconds; done += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

// Rectángulo (en píxeles) que ocupan los píxeles no transparentes, y el color de uno dado.
Future<({ui.Rect box, ByteData data, int width})> decode(WidgetTester tester, String path) async {
  return (await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(await File(path).readAsBytes());
    final image = (await codec.getNextFrame()).image;
    final data = (await image.toByteData())!;
    var left = image.width, top = image.height, right = 0, bottom = 0;
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        if (data.getUint8((y * image.width + x) * 4 + 3) > 10) {
          left = left < x ? left : x;
          top = top < y ? top : y;
          right = right > x ? right : x;
          bottom = bottom > y ? bottom : y;
        }
      }
    }
    return (box: ui.Rect.fromLTRB(left.toDouble(), top.toDouble(), right + 1, bottom + 1), data: data, width: image.width);
  }))!;
}

void main() {
  setUpAll(loadRealisticFonts);
  setUp(AuthIntroPolicy.reset);

  group('estado final', () {
    testWidgets('saltar la intro con un toque deja exactamente el estado final de la intro completa', (tester) async {
      await pumpIntro(tester);
      await advance(tester, 2000);
      await tester.pumpAndSettle();
      final played = await capture(tester);
      expect(find.text('Tus cuentas,'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      AuthIntroPolicy.reset();
      await pumpIntro(tester);
      await advance(tester, 500);
      expect(await capture(tester), isNot(played), reason: 'a mitad la intro aún se ve en marcha');
      await tester.tapAt(const Offset(192, 400));
      await tester.pumpAndSettle();
      expect(await capture(tester), played);
    });

    testWidgets('con reducir movimiento el estado final es el mismo', (tester) async {
      await pumpIntro(tester);
      await advance(tester, 2000);
      await tester.pumpAndSettle();
      final played = await capture(tester);

      await tester.pumpWidget(const SizedBox());
      AuthIntroPolicy.reset();
      await pumpIntro(tester, reduceMotion: true);
      await tester.pumpAndSettle();
      expect(await capture(tester), played);
    });
  });

  group('cuándo se reproduce', () {
    testWidgets('con reducir movimiento no queda ningún fotograma programado, ni siquiera por las tarjetas', (tester) async {
      await pumpIntro(tester, reduceMotion: true, floating: true);
      await tester.pumpAndSettle();
      expect(find.text('Tus cuentas,'), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pump(const Duration(seconds: 3));
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('con sesión no se reproduce la intro: carga y fundido a la app', (tester) async {
      await pumpIntro(tester, signedIn: true);
      await tester.pump();
      expect(find.byType(SplashFrame), findsWidgets, reason: 'se mantiene la pantalla de carga mientras se resuelve');
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(AuthScreen), findsNothing);
        expect(find.text('Tus cuentas,'), findsNothing);
      }
      await tester.pumpAndSettle();
      expect(find.byType(SplashFrame), findsNothing, reason: 'la capa de carga desaparece');
    });

    testWidgets('el fundido de salida con sesión dura 200 ms como máximo', (tester) async {
      await pumpIntro(tester, signedIn: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      await tester.pump(const Duration(milliseconds: 210));
      await tester.pump(const Duration(milliseconds: 20));
      expect(find.byType(SplashFrame), findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('sin sesión se reproduce y se rehace entera tras paused y resumed', (tester) async {
      await pumpIntro(tester);
      final first = <Uint8List>[];
      await tester.pump();
      first.add(await capture(tester));
      await advance(tester, 500);
      first.add(await capture(tester));
      await advance(tester, 1500);
      await tester.pumpAndSettle();
      first.add(await capture(tester));
      expect(first[0], isNot(first[2]));
      expect(first[1], isNot(first[2]));

      final lifecycle = tester.binding;
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(await capture(tester), first[2], reason: 'en segundo plano la pantalla no se toca');
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(await capture(tester), first[0], reason: 'vuelve a empezar desde el primer fotograma');
      await advance(tester, 500);
      expect(await capture(tester), first[1], reason: 'a 500 ms va por el mismo punto');
      await advance(tester, 1500);
      await tester.pumpAndSettle();
      expect(await capture(tester), first[2], reason: 'acaba en el mismo estado final');
    });

    testWidgets('la formulario está usable (todo visible) a 1,4 s', (tester) async {
      await pumpIntro(tester);
      await advance(tester, 1450);
      for (final text in ['Tus cuentas,', 'Entrar', 'Continuar con Google']) {
        final opacities = tester.widgetList<Opacity>(find.ancestor(of: find.text(text), matching: find.byType(Opacity)));
        expect(opacities.every((o) => o.opacity == 1), isTrue, reason: text);
      }
      await tester.pumpAndSettle();
    });
  });

  group('empalme con la pantalla nativa', () {
    testWidgets('el primer fotograma de Flutter pinta el verde y el logo con las medidas del recurso nativo', (tester) async {
      final logo = await decode(tester, 'assets/brand/splash_logo_512.png');
      final k = splashCanvas / 512;
      expect(logo.box.width * k, closeTo(splashLogoSize, 0.3));
      expect(logo.box.height * k, closeTo(splashLogoSize, 0.3));
      expect(logo.box.center.dx, closeTo(256, 1), reason: 'centrado en el lienzo');
      expect(logo.box.center.dy, closeTo(256, 1));

      int pixel(double dx, double dy) {
        final i = ((dy.round()) * logo.width + dx.round()) * 4;
        return (logo.data.getUint8(i + 3) << 24) |
            (logo.data.getUint8(i) << 16) |
            (logo.data.getUint8(i + 1) << 8) |
            logo.data.getUint8(i + 2);
      }

      final left = logo.box.left, top = logo.box.top, side = (splashLogoSize - 7) / 2 / k, step = side + 28;
      expect(pixel(left + side / 2, top + side / 2), 0xFFFFFFFF, reason: 'arriba a la izquierda, blanco');
      expect(pixel(left + step + side / 2, top + side / 2), 0xFF9FE3C8, reason: 'arriba a la derecha, menta');
      expect(pixel(left + side / 2, top + step + side / 2) >> 24, lessThan(255), reason: 'abajo a la izquierda, menta translúcido');
      expect(pixel(left + step + side / 2, top + step + side / 2), 0xFFFFFFFF, reason: 'abajo a la derecha, blanco');

      tester.view.physicalSize = const Size(384, 832);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepaintBoundary(
          key: _boundary,
          child: const Directionality(textDirection: TextDirection.ltr, child: SplashFrame()),
        ),
      );
      final frame = await capture(tester);
      int at(double x, double y) {
        final i = (y.round() * 384 + x.round()) * 4;
        return (frame[i + 3] << 24) | (frame[i] << 16) | (frame[i + 1] << 8) | frame[i + 2];
      }

      expect(at(2, 2), 0xFF0B4A37, reason: 'fondo verde a pantalla completa');
      expect(at(381, 829), 0xFF0B4A37);
      // El logo está centrado: su esquina superior izquierda queda a la mitad menos la mitad del logo.
      final origin = 192 - splashLogoSize / 2, originY = 416 - splashLogoSize / 2;
      expect(at(origin + 3, originY + 12), 0xFFFFFFFF);
      expect(at(origin + splashLogoSize - 3, originY + 12), 0xFF9FE3C8);
    });

    testWidgets('el icono de Android 12 mide lo mismo que el del resto: 53,5 dp dentro de un lienzo de 288 dp', (tester) async {
      for (final (folder, density) in [('mdpi', 1.0), ('hdpi', 1.5), ('xhdpi', 2.0), ('xxhdpi', 3.0), ('xxxhdpi', 4.0)]) {
        for (final prefix in ['drawable', 'drawable-night']) {
          final image = await decode(tester, 'android/app/src/main/res/$prefix-$folder/android12splash.png');
          expect(image.width, (288 * density).round(), reason: '$prefix-$folder: lienzo de 288 dp');
          expect(image.box.width / density, closeTo(splashLogoSize, 1), reason: '$prefix-$folder: logo de 53,5 dp');
          expect(image.box.center.dx / density, closeTo(144, 1), reason: '$prefix-$folder: centrado');
          expect(image.box.width / density, lessThan(192), reason: 'cabe dentro del círculo visible de 192 dp');
        }
      }
    });
  });
}
