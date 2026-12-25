# Cuadra móvil

App móvil (Flutter, Android e iOS) de Cuadra, un gestor de finanzas personales. Comparte proyecto de Firebase y modelo de datos con la web de Cuadra (repositorio aparte), así que una misma cuenta ve lo mismo en las dos.

## Funciones

- **Acceso**: correo y contraseña, Google, recuperación de contraseña, registro y bienvenida inicial.
- **Resumen**: saldo con su evolución, ingresos y gastos del mes, últimos movimientos y resumen de espacios compartidos.
- **Movimientos**: lista por días, filtros (todos, míos, de espacios, tipo, categoría, cuenta y mes), búsqueda, alta con teclado numérico propio, edición y traspasos entre cuentas.
- **Cuentas**: tarjetas apiladas con saldo, movimiento del mes y último apunte; traspasos y archivado.
- **Deudas**: tarjetas de crédito y préstamos, con límite, cargos, financiaciones y pagos.
- **Ahorros**: metas con portada, aportaciones y retiradas.
- **Presupuestos y estadísticas**: límite mensual por categoría, comparación por meses y reparto del gasto.
- **Espacios compartidos**: gastos repartidos entre varias personas, saldos, pagos entre miembros e invitaciones por correo.
- **Perfil y apariencia**: avatar, nombre, contraseña, tema claro u oscuro y color de acento.
- **Modo demostración**: toda la app con datos ficticios en memoria, sin Firebase ni red.

Todavía no incluye gastos fijos, liquidación automática, importación y exportación de datos, ni foto de perfil subida desde el móvil. No hay capturas en este repositorio.

## Tecnologías

Flutter 3.44 y Dart 3.12, Riverpod 3 (sin generación de código), go_router, Firebase (Auth y Cloud Firestore), `google_fonts` (Space Grotesk e Inter), `flutter_svg` y `package_info_plus`. Los iconos y la pantalla de arranque se generan con `flutter_launcher_icons` y `flutter_native_splash`.

## Ejecutar

Requisitos: Flutter 3.44 o superior y, para compilar para iOS, Xcode.

```bash
flutter pub get
```

**Demostración** (datos ficticios, sin Firebase ni red; lo que se cambie desaparece al cerrar la app). Arranca en la pantalla de acceso y entra con cualquier correo y contraseña, o con el botón de Google:

```bash
flutter run -t lib/main_dev.dart
```

Para saltarse el acceso y entrar directamente:

```bash
flutter run -t lib/main_dev.dart --dart-define=SKIP_LOGIN=true
```

**Real** (Firebase de verdad, los mismos datos que la web). Necesita la configuración de Firebase, que no está en el repositorio: sigue [docs/firebase.md](docs/firebase.md) antes.

```bash
flutter run -t lib/main_pro.dart
```

Prueba la versión real solo con una cuenta de pruebas, nunca con una cuenta con datos reales.

## Calidad

```bash
flutter analyze
flutter test
```

Los tests no usan Firebase, SMS ni ningún servicio real: solo repositorios en memoria y servicios falsos.

## Estructura

```
lib/
  core/       formato (dinero, fechas), tema y contraste, widgets, gráficas, portadas, movimiento
  domain/     modelos y lógica pura (saldos, resúmenes, presupuestos, repartos); se prueba sin Flutter
  data/       repositorios (Firestore y memoria) y servicios (auth, perfil)
  providers/  Riverpod: datos, acciones y sesión
  features/   pantallas: auth, shell, dashboard, transactions, accounts, debts, goals, budgets, stats, spaces, more, profile, settings, onboarding
  dev/        sesión y datos ficticios de la demostración
  main_dev.dart, main_pro.dart   los dos arranques
test/         tests de lógica, acciones y pantallas, con repositorios en memoria
docs/         arquitectura, Firebase, desarrollo y modelo de datos
assets/brand/ logotipo e iconos
```

## Documentación

- [Arquitectura](docs/arquitectura.md)
- [Configurar Firebase](docs/firebase.md)
- [Desarrollo](docs/desarrollo.md)
- [Modelo de datos](docs/modelo-firestore.md)
- [Cómo contribuir](CONTRIBUTING.md)
