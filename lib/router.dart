import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/accounts/accounts_screen.dart';
import 'features/auth/auth_screen.dart';
import 'features/auth/signup_screen.dart';
import 'features/budgets/budgets_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/debts/debts_screen.dart';
import 'features/goals/goals_screen.dart';
import 'features/profile/appearance_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/more/more_screen.dart';
import 'features/settings/categories_screen.dart';
import 'features/shell/app_shell.dart';
import 'features/shell/splash_screen.dart';
import 'features/spaces/space_detail_screen.dart';
import 'features/spaces/spaces_screen.dart';
import 'features/stats/stats_screen.dart';
import 'features/transactions/transactions_screen.dart';
import 'providers/providers.dart';

// Navegador raíz: lo que se abre en él queda por encima de la barra flotante (editar el perfil, el detalle de una deuda).
final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authStateProvider, (previous, next) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/dashboard',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final location = state.matchedLocation;
      if (!auth.hasValue) return location == '/splash' ? null : '/splash';
      if (auth.value == null) return location == '/auth' || location == '/signup' ? null : '/auth';
      if (location == '/auth' || location == '/signup' || location == '/splash') return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/auth', builder: (context, state) => const AuthScreen()),
      GoRoute(path: '/signup', builder: (context, state) => const SignUpScreen()),
      // Fuera del shell: al abrirla desde cualquier pestaña, la pestaña de debajo no cambia y al volver sigue siendo la misma.
      GoRoute(path: '/profile', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const ProfileScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/dashboard', builder: (context, state) => const DashboardScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/transactions', builder: (context, state) => const TransactionsScreen())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/spaces',
                builder: (context, state) => const SpacesScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) => SpaceDetailScreen(spaceId: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/more',
                builder: (context, state) => const MoreScreen(),
                routes: [
                  GoRoute(path: 'accounts', builder: (context, state) => const AccountsScreen()),
                  GoRoute(path: 'budgets', builder: (context, state) => const BudgetsScreen()),
                  GoRoute(path: 'stats', builder: (context, state) => const StatsScreen()),
                  GoRoute(path: 'goals', builder: (context, state) => const GoalsScreen()),
                  GoRoute(path: 'debts', builder: (context, state) => const DebtsScreen()),
                  GoRoute(path: 'categories', builder: (context, state) => const CategoriesScreen()),
                  GoRoute(path: 'appearance', builder: (context, state) => const AppearanceScreen()),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
