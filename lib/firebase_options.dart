import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

// Marcador: `flutterfire configure` lo sustituye por el archivo real del proyecto Firebase.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    throw UnsupportedError(
      'Falta la configuración de Firebase. Ejecuta `flutterfire configure --project=cuadra-d5387` en la raíz del proyecto.',
    );
  }
}
