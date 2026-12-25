import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';

import 'bootstrap.dart';
import 'firebase_options.dart';

// Producción: Firebase real, la misma cuenta y los mismos datos que la web.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await runCuadra();
}
