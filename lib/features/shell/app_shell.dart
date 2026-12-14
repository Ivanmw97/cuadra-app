import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/ui/widgets.dart';
import '../../providers/providers.dart';
import '../onboarding/onboarding_screen.dart';
import 'splash_screen.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boot = ref.watch(bootstrapProvider);
    return boot.when(
      loading: () => const SplashScreen(),
      error: (error, stack) => _BootError(onRetry: () => ref.invalidate(bootstrapProvider)),
      data: (_) => _OnboardingGate(
        child: Scaffold(
          body: shell,
          bottomNavigationBar: NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: (index) => shell.goBranch(index, initialLocation: index == shell.currentIndex),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Resumen'),
              NavigationDestination(icon: Icon(Icons.swap_horiz), label: 'Movimientos'),
              NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet), label: 'Cuentas'),
              NavigationDestination(icon: Icon(Icons.donut_small_outlined), selectedIcon: Icon(Icons.donut_small), label: 'Presupuestos'),
              NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Estadísticas'),
            ],
          ),
        ),
      ),
    );
  }
}

// La bienvenida es solo para quien empieza de cero: sin perfil completado y sin ningún movimiento.
class _OnboardingGate extends ConsumerWidget {
  const _OnboardingGate({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final accounts = ref.watch(accountsProvider);
    final categories = ref.watch(categoriesProvider);
    final movements = ref.watch(movementsProvider);
    final dismissed = ref.watch(onboardingDismissedProvider);

    final needed = !dismissed &&
        profile.hasValue &&
        !(profile.value?.onboarded ?? false) &&
        movements.hasValue &&
        movements.items.isEmpty &&
        accounts.items.isNotEmpty &&
        categories.items.isNotEmpty;

    return Stack(
      children: [
        child,
        if (needed) const Positioned.fill(child: OnboardingScreen()),
      ],
    );
  }
}

class _BootError extends StatelessWidget {
  const _BootError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const EmptyState(icon: Icons.cloud_off_outlined, title: 'No se pudo preparar tu cuenta', text: 'Revisa tu conexión e inténtalo de nuevo.'),
              AppButton(label: 'Reintentar', onPressed: onRetry),
            ],
          ),
        ),
      ),
    );
  }
}
