import 'package:flutter/widgets.dart';

import 'bootstrap.dart';
import 'dev/fake_services.dart';
import 'dev/mock_data.dart';
import 'providers/providers.dart';

// Demostración: sesión y datos ficticios en memoria, sin Firebase ni red. Lo que se cambie desaparece al cerrar la app.
// Arranca en el acceso; con --dart-define=SKIP_LOGIN=true entra directo.
const _skipLogin = bool.fromEnvironment('SKIP_LOGIN');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await runCuadra(
    overrides: [
      authServiceProvider.overrideWithValue(FakeAuthService(signedIn: _skipLogin)),
      profileServiceProvider.overrideWithValue(FakeProfileService(mockProfile)),
      repositoriesProvider.overrideWithValue(buildMockRepositories()),
      spacesRepositoryProvider.overrideWithValue(buildMockSpaces()),
    ],
  );
}
