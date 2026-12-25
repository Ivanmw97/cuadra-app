import 'package:cuadra/dev/fake_services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sin sesión arranca en el acceso y cualquier credencial entra a la demo', () async {
    final auth = FakeAuthService(signedIn: false);
    final states = <Object?>[];
    final sub = auth.changes().listen(states.add);
    await Future<void>.delayed(Duration.zero);

    await auth.signIn('cualquiera@x.com', 'lo-que-sea');
    expect(states, [null, FakeAuthService.user]);
    await sub.cancel();
  });

  test('Google y registro también entran sin llamar a nada real', () async {
    final google = FakeAuthService(signedIn: false);
    expect((await google.signInWithGoogle()).user, FakeAuthService.user);
    final signUp = FakeAuthService(signedIn: false);
    expect(await signUp.signUp('a@b.com', '123456'), FakeAuthService.user);
  });

  test('con sesión previa entra directo y cerrar sesión vuelve al acceso', () async {
    final auth = FakeAuthService();
    final states = <Object?>[];
    final sub = auth.changes().listen(states.add);
    await Future<void>.delayed(Duration.zero);
    await auth.signOut();
    expect(states, [FakeAuthService.user, null]);
    await sub.cancel();
  });
}
