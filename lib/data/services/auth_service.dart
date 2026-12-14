import 'package:firebase_auth/firebase_auth.dart' as fb;

class AppUser {
  const AppUser({required this.id, required this.email, this.providers = const []});

  final String id;
  final String email;
  final List<String> providers;

  bool get hasPassword => providers.contains('password');
}

class GoogleSignInResult {
  const GoogleSignInResult(this.user, this.displayName);

  final AppUser user;
  final String? displayName;
}

abstract class AuthService {
  Stream<AppUser?> changes();

  Future<AppUser> signIn(String email, String password);

  Future<AppUser> signUp(String email, String password);

  Future<GoogleSignInResult> signInWithGoogle();

  Future<void> sendPasswordReset(String email);

  Future<void> changePassword(String currentPassword, String newPassword);

  Future<void> signOut();
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService([fb.FirebaseAuth? auth]) : _auth = auth ?? fb.FirebaseAuth.instance;

  final fb.FirebaseAuth _auth;

  AppUser _map(fb.User user) => AppUser(
        id: user.uid,
        email: user.email ?? '',
        providers: user.providerData.map((p) => p.providerId).toList(),
      );

  @override
  Stream<AppUser?> changes() => _auth.authStateChanges().map((user) => user == null ? null : _map(user));

  @override
  Future<AppUser> signIn(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(email: email, password: password);
    return _map(credential.user!);
  }

  @override
  Future<AppUser> signUp(String email, String password) async {
    final credential = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    return _map(credential.user!);
  }

  @override
  Future<GoogleSignInResult> signInWithGoogle() async {
    final credential = await _auth.signInWithProvider(fb.GoogleAuthProvider());
    return GoogleSignInResult(_map(credential.user!), credential.user?.displayName);
  }

  @override
  Future<void> sendPasswordReset(String email) => _auth.sendPasswordResetEmail(email: email);

  @override
  Future<void> changePassword(String currentPassword, String newPassword) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) throw StateError('No hay sesión iniciada');
    await user.reauthenticateWithCredential(fb.EmailAuthProvider.credential(email: email, password: currentPassword));
    await user.updatePassword(newPassword);
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
