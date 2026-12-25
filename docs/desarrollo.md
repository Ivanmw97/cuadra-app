# Desarrollo

## Ramas

- `main`: versión estable. Solo recibe lo que ya está probado en `develop`.
- `develop`: rama de integración y de trabajo diario.
- `feature/<nombre>`, `fix/<nombre>`: ramas cortas que salen de `develop` y vuelven a ella con una solicitud de cambios.

## Commits

Formato `tipo(ámbito): mensaje`, en español y en infinitivo, sin número de ticket:

```
feat(resumen): reorganizar la cabecera
fix(perfil): activar Guardar solo si hay cambios
test(espacios): cubrir el reparto con céntimos sobrantes
docs(firebase): explicar las huellas SHA
```

Tipos habituales: `feat`, `fix`, `refactor`, `style`, `test`, `docs`, `build`, `chore`. Commits pequeños y coherentes, y cada uno debe compilar y pasar `flutter analyze`.

## Comandos

```bash
flutter pub get
flutter analyze
flutter test
dart format -l 140 lib test
```

Si cambias el logotipo o los iconos, regenera:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

## Tests

- Nunca llaman a Firebase, a SMS reales ni a servicios reales. Solo repositorios en memoria (`memoryRepositories`, `MemorySpacesRepository`) y servicios falsos (`FakeAuthService`, `FakeProfileService`).
- `test/support/harness.dart` monta una pantalla con datos de demostración y las medidas de un móvil real (barra de estado y de navegación). `test/support/app_harness.dart` monta la aplicación entera con su router.
- `test/support/fonts.dart` carga una fuente de anchos realistas: la de los tests por defecto es mucho más ancha y da falsos desbordamientos.
- Los tests de pantalla se comprueban a 384×832, 412×915 y 320×640 con fuente de 1,15, sin `RenderFlex overflowed`.

## Convenciones

- Estado con Riverpod 3 (`Notifier`, `AsyncNotifier`, `StreamProvider`), sin generación de código.
- Importes en céntimos enteros y fechas `AAAA-MM-DD`; los campos opcionales se omiten, nunca `null`.
- La lógica de saldos, resúmenes y repartos va en `lib/domain/logic` y es pura.
- Comentarios solo cuando explican el porqué.
- No se cambian pantallas, campos, textos ni flujos visibles sin acordarlo antes.
- Datos de prueba siempre en una cuenta de pruebas o en el emulador, nunca en una cuenta real: los datos se comparten con la web.
- Las reglas de Firestore no se tocan desde aquí.
