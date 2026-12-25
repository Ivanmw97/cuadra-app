import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/theme_prefs.dart';
import '../data/repositories/firestore_repository.dart';
import '../data/repositories/firestore_spaces_repository.dart';
import '../data/repositories/repository.dart';
import '../data/repositories/spaces_repository.dart';
import '../data/services/auth_service.dart';
import '../data/services/profile_service.dart';
import '../domain/logic/accounts.dart';
import '../domain/models/account.dart';
import '../domain/models/budget.dart';
import '../domain/models/category.dart';
import '../domain/models/debt.dart';
import '../domain/models/goal.dart';
import '../domain/models/movement.dart';
import '../domain/models/profile.dart';
import '../domain/models/space.dart';

extension AsyncItems<T> on AsyncValue<List<T>> {
  List<T> get items => value ?? <T>[];
}

final authServiceProvider = Provider<AuthService>((ref) => FirebaseAuthService());

final profileServiceProvider = Provider<ProfileService>((ref) => FirestoreProfileService());

final authStateProvider = StreamProvider<AppUser?>((ref) => ref.watch(authServiceProvider).changes());

final userIdProvider = Provider<String?>((ref) => ref.watch(authStateProvider).value?.id);

// Los tests lo sobrescriben con repositorios en memoria.
final repositoriesProvider = Provider<Repositories?>((ref) {
  final userId = ref.watch(userIdProvider);
  return userId == null ? null : firestoreRepositories(userId);
});

final movementsProvider = StreamProvider<List<Movement>>((ref) {
  final repos = ref.watch(repositoriesProvider);
  if (repos == null) return const Stream.empty();
  return repos.movements.watch().map((list) => [...list]..sort((a, b) => b.date.compareTo(a.date)));
});

final accountsProvider = StreamProvider<List<Account>>((ref) {
  final repos = ref.watch(repositoriesProvider);
  return repos == null ? const Stream.empty() : repos.accounts.watch();
});

final categoriesProvider = StreamProvider<List<Category>>((ref) {
  final repos = ref.watch(repositoriesProvider);
  return repos == null ? const Stream.empty() : repos.categories.watch();
});

final budgetsProvider = StreamProvider<List<Budget>>((ref) {
  final repos = ref.watch(repositoriesProvider);
  return repos == null ? const Stream.empty() : repos.budgets.watch();
});

final debtsProvider = StreamProvider<List<Debt>>((ref) {
  final repos = ref.watch(repositoriesProvider);
  return repos == null ? const Stream.empty() : repos.debts.watch();
});

final goalsProvider = StreamProvider<List<Goal>>((ref) {
  final repos = ref.watch(repositoriesProvider);
  return repos == null ? const Stream.empty() : repos.goals.watch();
});

final profileProvider = StreamProvider<ProfileData?>((ref) {
  final userId = ref.watch(userIdProvider);
  if (userId == null) return Stream.value(null);
  return ref.watch(profileServiceProvider).watch(userId);
});

final displayNameProvider = Provider<String>((ref) {
  final profile = ref.watch(profileProvider).value;
  final email = ref.watch(authStateProvider).value?.email;
  return (profile ?? const ProfileData()).displayName(email);
});

// Primera sesión de una cuenta: siembra las categorías y la cuenta principal si no existen en el servidor.
// Solo siembra si el servidor responde y está vacío; sin conexión no escribe nada para no duplicar datos que ya existan.
final bootstrapProvider = FutureProvider<void>((ref) async {
  final repos = ref.watch(repositoriesProvider);
  if (repos == null) return;

  final categories = await repos.categories.fetchRemote();
  if (categories != null && categories.isEmpty) {
    for (final category in defaultCategories) {
      await repos.categories.add(category);
    }
  }

  final accounts = await repos.accounts.fetchRemote();
  if (accounts != null && accounts.isEmpty) {
    await repos.accounts.add(
      const Account(id: '', name: 'Cuenta principal', kind: AccountKind.checking, initialCents: 0, color: 0, main: true),
    );
  }
});

class AccountViewNotifier extends Notifier<String> {
  static const all = 'all';

  @override
  String build() => all;

  void select(String id) => state = id;
}

// La cuenta que se mira se comparte entre Resumen y Estadísticas.
final accountViewProvider = NotifierProvider<AccountViewNotifier, String>(AccountViewNotifier.new);

// Cuenta elegida si sigue existiendo y está activa; null equivale a "todas las cuentas".
final viewAccountProvider = Provider<Account?>((ref) {
  final view = ref.watch(accountViewProvider);
  if (view == AccountViewNotifier.all) return null;
  final accounts = ref.watch(accountsProvider).items;
  return accounts.where((a) => a.id == view && !a.archived).firstOrNull;
});

final mainAccountIdProvider = Provider<String?>((ref) => mainAccountId(ref.watch(accountsProvider).items));

class OnboardingDismissedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void dismiss() => state = true;
}

final onboardingDismissedProvider = NotifierProvider<OnboardingDismissedNotifier, bool>(OnboardingDismissedNotifier.new);

// Se recuerda la última cuenta usada al apuntar un movimiento, como en la web.
class LastAccountNotifier extends Notifier<String?> {
  static const _key = 'last-account';

  @override
  String? build() => ref.read(sharedPreferencesProvider).getString(_key);

  Future<void> remember(String id) async {
    state = id;
    await ref.read(sharedPreferencesProvider).setString(_key, id);
  }
}

final lastAccountProvider = NotifierProvider<LastAccountNotifier, String?>(LastAccountNotifier.new);

// Los tests lo sobrescriben con MemorySpacesRepository.
final spacesRepositoryProvider = Provider<SpacesRepository?>((ref) {
  final userId = ref.watch(userIdProvider);
  return userId == null ? null : FirestoreSpacesRepository();
});

final spacesProvider = StreamProvider<List<Space>>((ref) {
  final repo = ref.watch(spacesRepositoryProvider);
  final userId = ref.watch(userIdProvider);
  if (repo == null || userId == null) return const Stream.empty();
  return repo.watchMine(userId);
});

// Espacios a los que me han invitado y aún no he aceptado.
final spaceInvitesProvider = StreamProvider<List<Space>>((ref) {
  final repo = ref.watch(spacesRepositoryProvider);
  final user = ref.watch(authStateProvider).value;
  if (repo == null || user == null || user.email.isEmpty) return const Stream.empty();
  return repo.watchInvites(user.email).map((list) => list.where((s) => !s.memberIds.contains(user.id)).toList());
});

final spaceExpensesProvider = StreamProvider.family<List<SharedExpense>, String>((ref, spaceId) {
  final repo = ref.watch(spacesRepositoryProvider);
  if (repo == null) return const Stream.empty();
  return repo.watchExpenses(spaceId).map((list) => [...list]..sort((a, b) => b.date.compareTo(a.date)));
});
