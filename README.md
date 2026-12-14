# Cuadra mobile

App móvil (Flutter, Android e iOS) de Cuadra, el gestor de finanzas personales. Comparte proyecto Firebase y modelo de datos con la web (`apps/financial-manager`), así que una misma cuenta ve lo mismo en las dos.

Nombre provisional: `cuadra`. Package id: `dev.ivanmendez.cuadra`.

## Primer arranque

El código está escrito sin SDK de Flutter a mano, así que la primera vez hay que generar las carpetas de plataforma y comprobar que compila.

```bash
cd ~/Dev/apps/cuadra-mobile

# Genera android/ e ios/ sin tocar lib/, pubspec.yaml ni test/
flutter create --org dev.ivanmendez --project-name cuadra --platforms android,ios .

# Conecta con el proyecto Firebase de la web y sobrescribe lib/firebase_options.dart
dart pub global activate flutterfire_cli
flutterfire configure --project=cuadra-d5387 --android-package-name=dev.ivanmendez.cuadra --ios-bundle-id=dev.ivanmendez.cuadra

flutter pub get
flutter analyze
flutter test
flutter run
```

Si `flutter create` dejara un `test/widget_test.dart` de plantilla, el nuestro no usa `MyApp`, así que no se pisa.

## Ajustes de plataforma

- **Android**: el `minSdk` sale de `flutter.minSdkVersion` (24 con Flutter 3.44); no hace falta tocarlo.
- **iOS**: plataforma 15 o superior (los plugins de Firebase lo piden). El proyecto usa Swift Package Manager y no tiene `Podfile`: `IPHONEOS_DEPLOYMENT_TARGET = 15.0` en `ios/Runner.xcodeproj/project.pbxproj`.
- **Fuentes**: `google_fonts` descarga Space Grotesk la primera vez que hay red. Si se quiere sin red, se pueden incluir los `.ttf` en `assets/google_fonts/`.
- **Google**: el inicio de sesión usa `FirebaseAuth.signInWithProvider(GoogleAuthProvider())`. Hay que registrar la huella SHA-1 en Firebase (Android) y el esquema de URL invertido (iOS), y probarlo en un dispositivo real.

## Reglas de Firestore

No cambian. Las de la web (`users/{uid}/{document=**}`) ya cubren la app móvil.

## Estructura

```
lib/
  core/       formato (dinero, fechas), tema, widgets, gráficas, errores
  domain/     modelos y lógica pura (saldos, resúmenes, presupuestos)
  data/       repositorios (Firestore y memoria) y servicios (auth, perfil)
  providers/  Riverpod: datos, acciones y sesión
  features/   pantallas: auth, shell, dashboard, transactions, accounts, budgets, stats, settings, onboarding
test/         tests de lógica y acciones, con repositorios en memoria
docs/         modelo de datos de Firestore
```

## Alcance de la v1

Acceso (correo y Google), onboarding, resumen, movimientos, cuentas (con traspasos y archivado), presupuestos, estadísticas, categorías y ajustes.

Aún no están: gastos fijos, deudas, objetivos, espacios compartidos, importación, notificaciones, modo invitado, avatar y foto de perfil, y la versión de escritorio. Los gastos fijos los sigue generando la web.
