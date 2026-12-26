<p align="center">
  <img src="assets/brand/icon_1024.png" alt="Logotipo de Cuadra" width="96">
</p>

<h1 align="center">Cuadra</h1>

<p align="center">
  <strong>Tus cuentas, claras.</strong><br>
  Finanzas personales y gastos compartidos en una app móvil rápida, clara y con modo claro y oscuro.
</p>

<p align="center">
  <a href="https://github.com/Ivanmw97/cuadra-app/releases/latest"><img alt="Última versión" src="https://img.shields.io/github/v/release/Ivanmw97/cuadra-app?color=0F6B4F&label=versi%C3%B3n"></a>
  <img alt="Plataformas: Android e iOS" src="https://img.shields.io/badge/plataformas-Android%20%7C%20iOS-0F6B4F">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.44-02569B?logo=flutter&logoColor=white">
  <img alt="Firebase" src="https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-FFCA28?logo=firebase&logoColor=black">
</p>

<p align="center">
  <img src="docs/capturas/portada.png" alt="Cuadra en claro y en oscuro: Resumen, Cuentas y Deudas" width="880">
</p>

Cuadra reúne en un solo sitio lo que entra y sale de tu dinero: cuentas, deudas, ahorros, presupuestos y los gastos que compartes con otras personas. Comparte proyecto de Firebase y modelo de datos con la web de Cuadra (repositorio aparte), así que una misma cuenta ve lo mismo en el móvil y en el navegador.

## Qué puedes hacer

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/capturas/ios/readme/04-movimientos-claro.png" alt="Movimientos agrupados por días" width="250"><br>
      <strong>Movimientos</strong><br>
      Todo lo que entra y sale, por días, con filtros, búsqueda y traspasos entre cuentas.
    </td>
    <td align="center" width="33%">
      <img src="docs/capturas/ios/readme/05-nuevo-movimiento-claro.png" alt="Alta de un movimiento con teclado numérico propio" width="250"><br>
      <strong>Alta en segundos</strong><br>
      Teclado numérico propio: importe, categoría, cuenta y fecha sin salir de la hoja.
    </td>
    <td align="center" width="33%">
      <img src="docs/capturas/ios/readme/07-espacio-detalle-claro.png" alt="Espacio compartido con saldos y gastos" width="250"><br>
      <strong>Espacios compartidos</strong><br>
      Gastos repartidos entre varias personas, saldos claros, pagos entre miembros e invitaciones por correo.
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="docs/capturas/ios/readme/09-deudas-claro.png" alt="Tarjetas de crédito y préstamos" width="250"><br>
      <strong>Deudas</strong><br>
      Tarjetas de crédito y préstamos, con límite, cargos, financiaciones y pagos.
    </td>
    <td align="center">
      <img src="docs/capturas/ios/readme/11-presupuestos-claro.png" alt="Presupuestos mensuales por categoría" width="250"><br>
      <strong>Presupuestos</strong><br>
      Un límite mensual por categoría y cuánto te queda de cada uno.
    </td>
    <td align="center">
      <img src="docs/capturas/ios/readme/12-estadisticas-claro.png" alt="Estadísticas de ingresos y gastos por meses" width="250"><br>
      <strong>Estadísticas</strong><br>
      Ingresos y gastos por meses y el reparto del gasto por categorías.
    </td>
  </tr>
</table>

Y además: metas de **ahorro** con portada, aportaciones y retiradas; **cuentas** en tarjetas apiladas; perfil con avatar, tema claro, oscuro o del sistema y color de acento; acceso con correo, Google y recuperación de contraseña.

### Claro y oscuro

<table>
  <tr>
    <td align="center"><img src="docs/capturas/ios/readme/04-movimientos-oscuro.png" alt="Movimientos en oscuro" width="200"></td>
    <td align="center"><img src="docs/capturas/ios/readme/05-nuevo-movimiento-oscuro.png" alt="Nuevo movimiento en oscuro" width="200"></td>
    <td align="center"><img src="docs/capturas/ios/readme/07-espacio-detalle-oscuro.png" alt="Espacio compartido en oscuro" width="200"></td>
    <td align="center"><img src="docs/capturas/ios/readme/11-presupuestos-oscuro.png" alt="Presupuestos en oscuro" width="200"></td>
  </tr>
</table>

Todas las pantallas, en claro y oscuro, en iPhone y en Android: **[galería completa](docs/galeria.md)**.

## Probarla sin cuenta

El **modo demostración** abre toda la app con datos ficticios en memoria, sin Firebase ni red. Lo que cambies desaparece al cerrarla.

```bash
flutter pub get
flutter run -t lib/main_dev.dart
```

Entra con cualquier correo y contraseña, o con el botón de Google. Para saltarte el acceso:

```bash
flutter run -t lib/main_dev.dart --dart-define=SKIP_LOGIN=true
```

Requisitos: Flutter 3.44 o superior y, para compilar para iOS, Xcode.

## Con datos reales

La versión real usa Firebase de verdad y los mismos datos que la web. Necesita la configuración de Firebase, que no está en el repositorio: sigue [docs/firebase.md](docs/firebase.md) antes.

```bash
flutter run -t lib/main_pro.dart
```

Prueba la versión real solo con una cuenta de pruebas, nunca con una cuenta con datos reales.

## Estado del proyecto

Versión [0.2.1](CHANGELOG.md) en desarrollo activo. Probada en un móvil Android y en el simulador de iPhone; todavía no en un iPhone físico. La conexión con Firebase real aún no se ha probado de extremo a extremo.

Aún no incluye gastos fijos, liquidación automática, importación y exportación de datos ni foto de perfil subida desde el móvil. Todo lo pendiente está en [mejoras y problemas conocidos](docs/mejoras-y-problemas-conocidos.md), y lo ya hecho en el [CHANGELOG](CHANGELOG.md).

## Tecnologías

Flutter 3.44 y Dart 3.12, Riverpod 3 (sin generación de código), go_router, Firebase (Auth y Cloud Firestore), `google_fonts` (Space Grotesk e Inter), `flutter_svg` y `package_info_plus`. Los iconos y la pantalla de arranque se generan con `flutter_launcher_icons` y `flutter_native_splash`.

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
docs/         arquitectura, Firebase, desarrollo, modelo de datos, galería y capturas
assets/brand/ logotipo e iconos
tool/         utilidades para generar las capturas
```

## Documentación

- [Galería de capturas](docs/galeria.md)
- [Arquitectura](docs/arquitectura.md)
- [Configurar Firebase](docs/firebase.md)
- [Desarrollo](docs/desarrollo.md)
- [Modelo de datos](docs/modelo-firestore.md)
- [Mejoras y problemas conocidos](docs/mejoras-y-problemas-conocidos.md)
- [Changelog](CHANGELOG.md)
- [Cómo contribuir](CONTRIBUTING.md)
