import 'package:flutter/material.dart';

import '../auth/auth_intro.dart';

// Pantalla de carga mientras arranca la sesión: la misma que pinta el sistema antes de Flutter y que sostiene la intro.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => const SplashFrame();
}
