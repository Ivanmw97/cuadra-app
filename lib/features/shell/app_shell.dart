import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/ui/widgets.dart';
import '../../providers/providers.dart';
import '../../providers/search_state.dart';
import '../onboarding/onboarding_screen.dart';
import '../../core/ui/nav_metrics.dart';
import 'floating_nav.dart';
import 'new_movement_sheet.dart';
import 'splash_screen.dart';
import 'tab_entry.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boot = ref.watch(bootstrapProvider);
    return boot.when(
      loading: () => const SplashScreen(),
      error: (error, stack) => _BootError(onRetry: () => ref.invalidate(bootstrapProvider)),
      data: (_) => _OnboardingGate(child: _Frame(shell: shell)),
    );
  }
}

// Contenido de la pestaña, barra flotante y botón +. Las hojas y pantallas de crear o editar se abren en el navegador raíz, encima de todo.
class _Frame extends ConsumerWidget {
  const _Frame({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // La barra se aparta mientras se busca en Movimientos (sin ruta propia a la que taparla).
    final searching = ref.watch(movementSearchActiveProvider);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(
            child: NavPresence(
              visible: !searching,
              child: TabEntry(index: shell.currentIndex, child: shell),
            ),
          ),
          FloatingBar(
            index: shell.currentIndex,
            onSelect: (index) => shell.goBranch(index, initialLocation: index == shell.currentIndex),
            hidden: searching,
          ),
          FloatingAddButton(onTap: () => showMovementSheet(context), hidden: searching),
        ],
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

    final needed =
        !dismissed &&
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
              const EmptyState(
                icon: Icons.cloud_off_outlined,
                title: 'No se pudo preparar tu cuenta',
                text: 'Revisa tu conexión e inténtalo de nuevo.',
              ),
              AppButton(label: 'Reintentar', onPressed: onRetry),
            ],
          ),
        ),
      ),
    );
  }
}
