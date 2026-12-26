import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/theme_prefs.dart';
import 'features/auth/auth_intro.dart';
import 'features/auth/auth_intro_policy.dart';
import 'features/auth/auth_layout.dart';
import 'router.dart';

class CuadraApp extends ConsumerWidget {
  const CuadraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(themePrefsProvider);
    return AuthIntroObserver(
      child: MaterialApp.router(
        title: 'Cuadra',
        debugShowCheckedModeBanner: false,
        routerConfig: ref.watch(routerProvider),
        theme: buildTheme(Brightness.light, prefs.accent),
        darkTheme: buildTheme(Brightness.dark, prefs.accent),
        themeMode: prefs.mode,
        builder: (context, child) {
          final media = MediaQuery.of(context);
          // Acceso y Registro leen la escala de texto del sistema sin el tope que lleva el resto de la app.
          return SystemTextScale(
            scaler: media.textScaler,
            child: MediaQuery(
              data: media.copyWith(textScaler: media.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.15)),
              child: AuthIntroLayer(child: child!),
            ),
          );
        },
        locale: const Locale('es', 'ES'),
        supportedLocales: const [Locale('es', 'ES')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );
  }
}
