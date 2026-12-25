import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models/entity.dart';
import 'providers.dart';

const _profileDefaults = {'currency': '€', 'theme': 'light'};

class AuthActions {
  AuthActions(this._ref);

  final Ref _ref;

  Future<void> signIn(String email, String password) => _ref.read(authServiceProvider).signIn(email, password);

  Future<void> signUp({required String email, required String password, required String firstName, required String lastName}) async {
    final user = await _ref.read(authServiceProvider).signUp(email, password);
    await _ref
        .read(profileServiceProvider)
        .save(
          user.id,
          withoutNulls({
            'email': user.email,
            'first_name': firstName,
            'last_name': lastName.isEmpty ? null : lastName,
            ..._profileDefaults,
          }),
        );
  }

  Future<void> signInWithGoogle() async {
    final result = await _ref.read(authServiceProvider).signInWithGoogle();
    final parts = (result.displayName ?? '').trim().split(RegExp(r'\s+'));
    final first = parts.first;
    final rest = parts.skip(1).join(' ');
    // Si ya tenía ficha (por ejemplo la de la web) no se toca.
    await _ref
        .read(profileServiceProvider)
        .ensure(
          result.user.id,
          withoutNulls({
            'email': result.user.email,
            'first_name': first.isEmpty ? null : first,
            'last_name': rest.isEmpty ? null : rest,
            ..._profileDefaults,
          }),
        );
  }

  Future<void> sendPasswordReset(String email) => _ref.read(authServiceProvider).sendPasswordReset(email);

  Future<void> changePassword(String current, String next) => _ref.read(authServiceProvider).changePassword(current, next);

  Future<void> signOut() => _ref.read(authServiceProvider).signOut();

  Future<void> saveProfile(Map<String, Object?> patch) async {
    final userId = _ref.read(userIdProvider);
    if (userId == null) return;
    await _ref.read(profileServiceProvider).save(userId, patch);
  }
}

final authActionsProvider = Provider<AuthActions>(AuthActions.new);
