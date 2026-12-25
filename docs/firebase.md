# Configurar Firebase en local

La app real (`lib/main_pro.dart`) necesita un proyecto de Firebase con Authentication y Cloud Firestore. Los archivos de configuración **no están en el repositorio**: se generan o descargan en cada equipo y están en el `.gitignore`. Todo lo que sigue usa nombres genéricos; sustituye `<proyecto>` y `<paquete>` por los tuyos.

> La demostración (`flutter run -t lib/main_dev.dart`) no necesita nada de esto.

## 1. Proyecto y aplicaciones

1. En la consola de Firebase usa el proyecto que comparte la web o crea uno de pruebas.
2. Registra una aplicación **Android** con tu identificador de paquete (el `applicationId` de `android/app/build.gradle.kts`) y otra **iOS** con tu identificador de empaquetado (el de `ios/Runner.xcodeproj`). Si cambias el identificador, cámbialo en ambos sitios.
3. Activa en **Authentication → Método de acceso**: correo y contraseña, y Google.
4. Crea la base de datos de **Cloud Firestore** si no existe.

## 2. Archivos de configuración

Hay dos formas; usa una.

**Con FlutterFire CLI** (genera todo):

```bash
dart pub global activate flutterfire_cli
flutterfire configure --project=<proyecto> --android-package-name=<paquete> --ios-bundle-id=<paquete>
```

Crea `lib/firebase_options.dart`, `firebase.json`, `android/app/google-services.json` y `ios/Runner/GoogleService-Info.plist`.

**A mano**: descarga desde la consola los dos archivos de cada plataforma y colócalos en:

| Archivo | Ubicación | Plantilla |
|---|---|---|
| `google-services.json` | `android/app/` | `android/app/google-services.json.example` |
| `GoogleService-Info.plist` | `ios/Runner/` | `ios/Runner/GoogleService-Info.plist.example` |

Las plantillas tienen los mismos campos con el valor `REPLACE_ME`. `lib/firebase_options.dart` lo genera `flutterfire configure`; `lib/firebase_options.dart.example` solo muestra la forma de la clase.

## 3. Inicio de sesión con Google

- **Android**: añade en la consola las huellas SHA-1 y SHA-256 de tu clave de firma y vuelve a descargar `google-services.json`. Para la clave de depuración:

  ```bash
  cd android && ./gradlew signingReport
  ```

  (o `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`). Repite con la clave de publicación cuando exista.
- **iOS**: el valor `REVERSED_CLIENT_ID` de `GoogleService-Info.plist` debe estar registrado como esquema de URL en `ios/Runner/Info.plist`.
- Pruébalo en un dispositivo real.

## 4. Reglas de Firestore

Las reglas de seguridad **se gestionan en el repositorio de la web**, no aquí. Esta app no las define ni las despliega. Cubren los datos personales (`users/{uid}/…`) y los espacios compartidos (`spaces/{id}` y `expenses`); los espacios no funcionan hasta que están publicadas.

## 5. Datos de prueba

Usa una cuenta de pruebas o el emulador de Firebase. Los datos son los mismos que ve la web, así que nunca pruebes con una cuenta que tenga datos reales.

## Archivos que no se suben

`google-services.json`, `GoogleService-Info.plist`, `firebase.json`, `lib/firebase_options.dart`, `.firebaserc`, claves de firma (`*.jks`, `*.keystore`, `key.properties`) y `local.properties`.
