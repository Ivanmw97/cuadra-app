import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/page.dart';
import '../../core/ui/profile_avatar.dart';
import '../../core/ui/widgets.dart';
import '../../providers/auth_actions.dart';
import '../../providers/providers.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final name = ref.watch(displayNameProvider);

    Widget tile(IconData icon, String title, String route) => Pressable(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push(route),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, size: 20, color: c.accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
              ),
              Icon(Icons.chevron_right, color: c.muted),
            ],
          ),
        ),
      ),
    );

    Widget group(String title, List<Widget> tiles) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            title,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.muted),
          ),
        ),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
          child: Column(children: tiles),
        ),
      ],
    );

    return TabPage(
      header: Text('Más', style: displayStyle(30, weight: FontWeight.w600, height: 1.6).copyWith(letterSpacing: -0.5)),
      children: [
        AppCard(
          onTap: () => context.push('/profile'),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              const MyAvatar(size: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      overflow: TextOverflow.ellipsis,
                      style: displayStyle(18, weight: FontWeight.w600),
                    ),
                    Text('Editar perfil', style: TextStyle(fontSize: 12, color: c.muted)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: c.muted),
            ],
          ),
        ),
        group('Dinero', [
          tile(Icons.account_balance_wallet_outlined, 'Cuentas', '/more/accounts'),
          tile(Icons.credit_card_outlined, 'Deudas', '/more/debts'),
          tile(Icons.savings_outlined, 'Ahorros', '/more/goals'),
          tile(Icons.donut_small_outlined, 'Presupuestos', '/more/budgets'),
          tile(Icons.bar_chart_outlined, 'Estadísticas', '/more/stats'),
          tile(Icons.category_outlined, 'Categorías', '/more/categories'),
        ]),
        group('Preferencias', [tile(Icons.palette_outlined, 'Apariencia', '/more/appearance')]),
        group('App', [const _AboutTile()]),
        AppButton(
          label: 'Cerrar sesión',
          kind: ButtonKind.secondary,
          icon: Icons.logout,
          block: true,
          onPressed: () => ref.read(authActionsProvider).signOut(),
        ),
      ],
    );
  }
}

// Nombre de la app y su versión, leída del paquete instalado.
class _AboutTile extends StatelessWidget {
  const _AboutTile();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(14)),
            child: Icon(Icons.info_outline, size: 20, color: c.accent),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Text('Acerca de Cuadra', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
          ),
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snapshot) =>
                Text(snapshot.hasData ? 'Versión ${snapshot.data!.version}' : '', style: TextStyle(fontSize: 13, color: c.muted)),
          ),
        ],
      ),
    );
  }
}
