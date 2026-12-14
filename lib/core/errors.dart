import 'package:firebase_core/firebase_core.dart' show FirebaseException;

const _messages = {
  'invalid-credential': 'Correo o contraseña incorrectos.',
  'wrong-password': 'Correo o contraseña incorrectos.',
  'user-not-found': 'Correo o contraseña incorrectos.',
  'email-already-in-use': 'Ya existe una cuenta con este correo.',
  'weak-password': 'La contraseña debe tener al menos 6 caracteres.',
  'invalid-email': 'El correo no es válido.',
  'too-many-requests': 'Demasiados intentos. Prueba de nuevo en un rato.',
  'network-request-failed': 'Sin conexión. Revisa tu red.',
  'unavailable': 'Sin conexión. Revisa tu red.',
  'canceled': 'Has cancelado el inicio de sesión.',
  'web-context-canceled': 'Has cancelado el inicio de sesión.',
  'requires-recent-login': 'Vuelve a iniciar sesión para hacer esto.',
  'permission-denied': 'No tienes permiso para hacer esto.',
};

String errorMessage(Object error, {String fallback = 'Ha ocurrido un error. Inténtalo de nuevo.'}) {
  if (error is FirebaseException) return _messages[error.code] ?? error.message ?? fallback;
  return fallback;
}
