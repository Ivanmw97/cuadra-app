import 'package:cuadra/core/theme/app_colors.dart';
import 'package:cuadra/core/theme/app_theme.dart';
import 'package:cuadra/core/theme/theme_prefs.dart';
import 'package:cuadra/dev/fake_services.dart';
import 'package:cuadra/dev/mock_data.dart';
import 'package:cuadra/features/auth/auth_intro_policy.dart';
import 'package:cuadra/features/auth/auth_screen.dart';
import 'package:cuadra/features/auth/signup_screen.dart';
import 'package:cuadra/providers/providers.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

late ProviderContainer container;

Future<void> pump(
  WidgetTester tester,
  Widget screen, {
  bool reduceMotion = false,
  double width = 360,
  double scale = 1.15,
  FakeAuthService? auth,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  container = ProviderContainer(
    overrides: [
      authServiceProvider.overrideWithValue(auth ?? FakeAuthService(signedIn: false)),
      profileServiceProvider.overrideWithValue(FakeProfileService(mockProfile)),
      sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
    ],
  );
  addTearDown(container.dispose);
  container.listen(authStateProvider, (_, _) {});
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: buildTheme(Brightness.light, AccentId.esmeralda),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: reduceMotion),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
}

void main() {
  setUp(AuthIntroPolicy.reset);

  testWidgets('la secuencia del acceso se reproduce entera sin errores y deja el formulario', (tester) async {
    await pump(tester, const AuthScreen());
    for (var i = 0; i < 45; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Bienvenido'), findsOneWidget);
    expect(find.text('Continuar con Google'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
  });

  testWidgets('con reducir movimiento aparece el estado final sin secuencia', (tester) async {
    await pump(tester, const AuthScreen(), reduceMotion: true);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.text('Bienvenido'), findsOneWidget);
  });

  testWidgets('Entrar con cualquier correo y contraseña entra a la demo', (tester) async {
    await pump(tester, const AuthScreen(), reduceMotion: true);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.widgetWithText(TextField, 'Correo electrónico'), 'cualquiera@x.com');
    await tester.enterText(find.widgetWithText(TextField, 'Contraseña'), 'lo-que-sea');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(container.read(authStateProvider).value, FakeAuthService.user);
  });

  testWidgets('sin correo válido no entra y avisa', (tester) async {
    await pump(tester, const AuthScreen(), reduceMotion: true);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe un correo válido.'), findsOneWidget);
    expect(container.read(authStateProvider).value, isNull);
  });

  testWidgets('Continuar con Google entra a la demo', (tester) async {
    await pump(tester, const AuthScreen(), reduceMotion: true);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.ensureVisible(find.text('Continuar con Google'));
    await tester.tap(find.text('Continuar con Google'));
    await tester.pumpAndSettle();
    expect(container.read(authStateProvider).value, FakeAuthService.user);
  });

  testWidgets('el registro se construye en 320 px con fuente grande y valida los campos', (tester) async {
    await pump(tester, const SignUpScreen(), width: 320);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Crea tu cuenta'), findsOneWidget);
    await tester.ensureVisible(find.text('Registrarse con Google'));
    expect(find.text('Registrarse con Google'), findsOneWidget);
    await tester.ensureVisible(find.text('Crear cuenta'));
    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe tu nombre.'), findsOneWidget);
    expect(find.text('Debes aceptar los términos para crear la cuenta.'), findsOneWidget);
  });

  group('estado final del acceso', () {
    final boundary = GlobalKey();

    Future<Uint8List> capture(WidgetTester tester) async {
      final object = tester.renderObject<RenderRepaintBoundary>(find.byKey(boundary));
      return (await tester.runAsync(() async {
        final image = await object.toImage();
        final data = await image.toByteData();
        return data!.buffer.asUint8List();
      }))!;
    }

    Future<Uint8List> render(WidgetTester tester, {required bool suppressed, bool reduceMotion = false}) async {
      AuthIntroPolicy.suppressed = suppressed;
      await pump(
        tester,
        RepaintBoundary(key: boundary, child: const AuthScreen()),
        reduceMotion: reduceMotion,
        width: 384,
        scale: 1,
      );
      if (suppressed || reduceMotion) {
        await tester.pump();
      } else {
        for (var i = 0; i < 46; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }
      await tester.pumpAndSettle();
      return capture(tester);
    }

    testWidgets('saltar la secuencia deja exactamente el último fotograma: panel, marca y campos', (tester) async {
      final played = await render(tester, suppressed: false);
      await tester.pumpWidget(const SizedBox());
      final skipped = await render(tester, suppressed: true);
      expect(skipped, played);
    });

    testWidgets('la captura distingue un fotograma intermedio del final, así que la comparación es significativa', (tester) async {
      AuthIntroPolicy.suppressed = false;
      await pump(tester, RepaintBoundary(key: boundary, child: const AuthScreen()), width: 384, scale: 1);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final middle = await capture(tester);
      for (var i = 0; i < 36; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
      final end = await capture(tester);
      expect(middle, isNot(end));
      expect(end.toSet().length, greaterThan(20), reason: 'la imagen no está vacía');
    });

    testWidgets('con reducir movimiento sale el mismo estado final', (tester) async {
      final played = await render(tester, suppressed: false);
      await tester.pumpWidget(const SizedBox());
      final reduced = await render(tester, suppressed: false, reduceMotion: true);
      expect(reduced, played);
    });

    testWidgets('al saltar la secuencia los campos están visibles desde el primer fotograma', (tester) async {
      AuthIntroPolicy.suppressed = true;
      await pump(tester, const AuthScreen());
      await tester.pump();
      for (final text in ['Bienvenido', 'Entrar', 'Continuar con Google']) {
        final opacities = tester.widgetList<Opacity>(find.ancestor(of: find.text(text), matching: find.byType(Opacity)));
        expect(opacities.every((o) => o.opacity == 1), isTrue, reason: text);
      }
    });
  });

  group('cuándo se reproduce la secuencia', () {
    testWidgets('al abrir sin sesión se reproduce, aunque el proceso siguiera vivo', (tester) async {
      AuthIntroPolicy.suppressed = true;
      await pump(tester, const AuthIntroObserver(child: SizedBox()), auth: FakeAuthService(signedIn: false));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(AuthIntroPolicy.suppressed, isFalse);
    });

    testWidgets('cerrar sesión desde dentro de la app la omite; pasar a segundo plano la reactiva', (tester) async {
      final auth = FakeAuthService();
      await pump(tester, const AuthIntroObserver(child: SizedBox()), auth: auth);
      await tester.pump();
      expect(AuthIntroPolicy.suppressed, isFalse);

      await auth.signOut();
      await tester.pump();
      expect(AuthIntroPolicy.suppressed, isTrue);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(AuthIntroPolicy.suppressed, isFalse);
    });

    testWidgets('entrar desde el acceso no la marca como omitida', (tester) async {
      final auth = FakeAuthService(signedIn: false);
      await pump(tester, const AuthIntroObserver(child: SizedBox()), auth: auth);
      await tester.pump();
      await auth.signIn('a@b.com', 'x');
      await tester.pump();
      expect(AuthIntroPolicy.suppressed, isFalse);
    });
  });

  group('al reabrir la app', () {
    final boundary = GlobalKey();

    Widget app() => AuthIntroObserver(
      child: RepaintBoundary(key: boundary, child: const AuthScreen()),
    );

    Future<Uint8List> capture(WidgetTester tester) async {
      final object = tester.renderObject<RenderRepaintBoundary>(find.byKey(boundary));
      return (await tester.runAsync(() async {
        final image = await object.toImage();
        final data = await image.toByteData();
        return data!.buffer.asUint8List();
      }))!;
    }

    // Fotogramas 0, 1 s y final de la secuencia, contados desde el primer fotograma tras montar o volver.
    Future<List<Uint8List>> frames(WidgetTester tester) async {
      final first = await capture(tester);
      await tester.pump(const Duration(seconds: 1));
      final middle = await capture(tester);
      for (var i = 0; i < 36; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
      return [first, middle, await capture(tester)];
    }

    Future<List<Uint8List>> firstRun(WidgetTester tester) async {
      await pump(tester, app(), width: 384, scale: 1);
      await tester.pump();
      return frames(tester);
    }

    void expectSame(List<Uint8List> actual, List<Uint8List> expected, String what) {
      expect(actual[0], expected[0], reason: '$what: empieza en el fotograma 0');
      expect(actual[1], expected[1], reason: '$what: a 1 s va por el mismo punto');
      expect(actual[2], expected[2], reason: '$what: acaba en el mismo estado final');
    }

    testWidgets('inactive, hidden, paused y resumed: la secuencia vuelve a empezar desde el fotograma 0', (tester) async {
      final reference = await firstRun(tester);
      expect(reference[0], isNot(reference[2]));

      final lifecycle = tester.binding;
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      // Mientras la app está en segundo plano la pantalla no se toca: sigue en su estado final.
      await tester.pump();
      expect(await capture(tester), reference[2]);

      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expectSame(await frames(tester), reference, 'tras volver');
    });

    testWidgets('si la app se pausa a mitad de la secuencia, al volver se rehace entera y no queda fija a medias', (tester) async {
      final reference = await firstRun(tester);
      await tester.pumpWidget(const SizedBox());
      AuthIntroPolicy.reset();

      await pump(tester, app(), width: 384, scale: 1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1500));
      final lifecycle = tester.binding;
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expectSame(await frames(tester), reference, 'tras volver a mitad de secuencia');
    });

    testWidgets('detached y reconstrucción del árbol: la secuencia empieza desde el fotograma 0', (tester) async {
      final reference = await firstRun(tester);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.detached);
      await tester.pumpWidget(const SizedBox());
      // Un proceso nuevo arranca ya en primer plano.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await pump(tester, app(), width: 384, scale: 1);
      await tester.pump();
      expectSame(await frames(tester), reference, 'tras reconstruir');
    });

    testWidgets('si se omite la secuencia al volver, el estado final se pinta completo', (tester) async {
      final reference = await firstRun(tester);
      await tester.pumpWidget(const SizedBox());
      // Se cerró sesión desde dentro de la app: no hay animación que repetir y se pinta el final de golpe.
      AuthIntroPolicy.suppressed = true;
      await pump(tester, app(), width: 384, scale: 1);
      await tester.pump();
      expect(await capture(tester), reference[2]);
      AuthIntroPolicy.epoch.value++;
      await tester.pump();
      expect(await capture(tester), reference[2]);
    });

    testWidgets('con reducir movimiento volver a primer plano deja el estado final', (tester) async {
      final reference = await firstRun(tester);
      await tester.pumpWidget(const SizedBox());
      await pump(tester, app(), reduceMotion: true, width: 384, scale: 1);
      await tester.pump();
      final lifecycle = tester.binding;
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      lifecycle.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(await capture(tester), reference[2]);
    });
  });
}
