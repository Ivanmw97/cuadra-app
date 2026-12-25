import 'dart:async';

import '../data/services/auth_service.dart';
import '../data/services/profile_service.dart';
import '../domain/models/profile.dart';

// Sesión ficticia para la versión de demostración: nada llama a Firebase ni a Google.
// Con `signedIn: false` la app arranca en el acceso y cualquier credencial entra a la demo.
class FakeAuthService implements AuthService {
  FakeAuthService({bool signedIn = true}) : _current = signedIn ? user : null;

  static const user = AppUser(id: 'demo', email: 'ivan@cuadra.demo', providers: ['password']);

  AppUser? _current;
  final _changes = StreamController<AppUser?>.broadcast(sync: true);

  @override
  Stream<AppUser?> changes() async* {
    yield _current;
    yield* _changes.stream;
  }

  AppUser _enter() {
    _current = user;
    _changes.add(user);
    return user;
  }

  @override
  Future<AppUser> signIn(String email, String password) async => _enter();

  @override
  Future<AppUser> signUp(String email, String password) async => _enter();

  @override
  Future<GoogleSignInResult> signInWithGoogle() async => GoogleSignInResult(_enter(), 'Iván');

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> changePassword(String currentPassword, String newPassword) async {}

  @override
  Future<void> signOut() async {
    _current = null;
    _changes.add(null);
  }
}

class FakeProfileService implements ProfileService {
  FakeProfileService(Map<String, Object?> initial) : _data = Map<String, Object?>.of(initial);

  final Map<String, Object?> _data;
  final _changes = StreamController<ProfileData?>.broadcast(sync: true);

  @override
  Stream<ProfileData?> watch(String userId) async* {
    yield ProfileData.fromMap(_data);
    yield* _changes.stream;
  }

  @override
  Future<void> save(String userId, Map<String, Object?> patch) async {
    _data.addAll(patch);
    _changes.add(ProfileData.fromMap(_data));
  }

  @override
  Future<void> ensure(String userId, Map<String, Object?> defaults) async {}
}
