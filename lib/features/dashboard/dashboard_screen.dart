import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/charts/charts.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/page.dart';
import '../../core/ui/profile_avatar.dart';
import '../../core/ui/widgets.dart';
import '../../domain/logic/accounts.dart';
import '../../domain/logic/summary.dart';
import '../../providers/providers.dart';
import '../spaces/spaces_screen.dart';
import '../transactions/movement_form.dart';
import '../transactions/movement_tile.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String _month = currentMonth();

  String _salute() {
    final hour = DateTime.now().hour;
    return hour < 13
        ? 'Buenos días'
        : hour < 21
        ? 'Buenas tardes'
        : 'Buenas noches';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accounts = ref.watch(accountsProvider).items;
    final categories = ref.watch(categoriesProvider).items;
    final movements = ref.watch(movementsProvider).items;
    final viewAccount = ref.watch(viewAccountProvider);
    final activeAccounts = accounts.where((a) => !a.archived).toList();

    final isCurrentMonth = _month == currentMonth();
    final elapsedDays = isCurrentMonth ? int.parse(today().substring(8, 10)) : daysInMonth(_month);

    final accountMovements = filterByAccount(movements, accounts, viewAccount?.id);
    final monthMovements = inMonth(accountMovements, _month);
    final summary = totals(monthMovements);
    final hasData = monthMovements.isNotEmpty;

    final prevMovements = inMonth(accountMovements, shiftMonth(_month, -1));

    final monthEnd = isCurrentMonth ? today() : '$_month-${daysInMonth(_month).toString().padLeft(2, '0')}';
    int balanceAt(String upTo) =>
        viewAccount != null ? balanceOf(viewAccount, accounts, movements, upTo: upTo) : totalBalance(accounts, movements, upTo: upTo);
    final balanceNow = balanceAt(monthEnd);
    final openingBalance = balanceAt(addDays('$_month-01', -1));

    final projection = prevMovements.isNotEmpty
        ? projectedBalanceFromHistory(summary.balance, prevMovements, elapsedDays)
        : projectedBalance(summary.income, summary.expense, elapsedDays, _month);

    final series = balanceSeries(accountMovements, _month, elapsedDays).map((v) => (v + openingBalance) / 100).toList();
    final recent = monthMovements.take(3).toList();
    final name = ref.watch(displayNameProvider);

    final spaces = ref.watch(spacesProvider).items;
    final spaceBalances = [for (final space in spaces) myBalanceIn(ref, space)];
    final owedInSpaces = spaceBalances.fold(0, (sum, v) => sum + v);

    // Foto y nombre llevan al perfil.
    final greeting = Semantics(
      button: true,
      label: 'Perfil de $name',
      excludeSemantics: true,
      child: Pressable(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => context.push('/profile'),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: c.line, width: 1),
                  ),
                  child: const Padding(padding: EdgeInsets.all(2), child: MyAvatar(size: 44)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_salute(), style: TextStyle(fontSize: 12, color: c.muted, height: 1.3)),
                      const SizedBox(height: 2),
                      Text(
                        name.split(' ').first,
                        overflow: TextOverflow.ellipsis,
                        style: displayStyle(24, weight: FontWeight.w600, height: 1.2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final monthChip = MonthChip(month: _month, onChanged: (month) => setState(() => _month = month));
    final accountChip = PillChip(
      label: viewAccount?.name ?? 'Todas las cuentas',
      maxWidth: 190,
      onTap: () async {
        final id = await showOptionsPicker<String>(
          context,
          title: 'Cuenta',
          value: viewAccount?.id ?? AccountViewNotifier.all,
          options: [const AppOption(AccountViewNotifier.all, 'Todas'), for (final a in activeAccounts) AppOption(a.id, a.name)],
        );
        if (id != null) ref.read(accountViewProvider.notifier).select(id);
      },
    );

    final recentGroups = recent.isEmpty
        ? null
        : MovementGroups(
            movements: recent,
            categories: categories,
            accounts: accounts,
            inlineDay: true,
            onTap: (m) => showMovementForm(context, editing: m),
          );

    return TabPage(
      // Debajo, en su propia fila, la cuenta (solo con varias) a la izquierda y el mes a la derecha: dos controles del mismo alto.
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          greeting,
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: activeAccounts.length > 1 ? MainAxisAlignment.spaceBetween : MainAxisAlignment.end,
            children: [
              if (activeAccounts.length > 1) Flexible(child: accountChip),
              monthChip,
            ],
          ),
        ],
      ),
      children: [
        _Hero(
          label: viewAccount != null ? viewAccount.name : 'Saldo disponible',
          balance: balanceNow,
          delta:
              '${formatSigned(summary.balance)} ${isCurrentMonth ? 'este mes' : 'ese mes'}'
              '${isCurrentMonth && hasData ? ' · Fin de mes ${formatMoney(openingBalance + projection)}' : ''}',
          series: hasData ? series : null,
        ),
        Row(
          children: [
            Expanded(
              child: _Stat(label: 'Ingresos', cents: summary.income, color: c.accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Stat(label: 'Gastos', cents: summary.expense, color: c.ink),
            ),
          ],
        ),
        if (recentGroups != null)
          recentGroups
        else if (!hasData)
          Text('Aún no hay movimientos este mes. Pulsa + para añadir el primero.', style: TextStyle(color: c.muted, fontSize: 14)),
        if (spaces.isNotEmpty)
          AppCard(
            onTap: () => context.go('/spaces'),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                _AvatarStack(names: [for (final space in spaces.take(1)) ...space.memberIds.map(space.nameOf).take(3)]),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${spaces.length} ${spaces.length == 1 ? 'espacio' : 'espacios'}',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        owedInSpaces > 0
                            ? 'Te deben ${formatMoney(owedInSpaces)}'
                            : owedInSpaces < 0
                            ? 'Debes ${formatMoney(-owedInSpaces)}'
                            : 'Estáis a mano',
                        style: TextStyle(fontSize: 12, color: c.muted),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: c.muted),
              ],
            ),
          ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.label, required this.balance, required this.delta, required this.series});

  final String label;
  final int balance;
  final String delta;
  final List<double>? series;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: LinearGradient(
          begin: const Alignment(-0.6, -1),
          end: const Alignment(0.6, 1),
          colors: c.heroGradient,
          stops: const [0, 0.55, 1],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: c.onHeroMuted)),
          const SizedBox(height: 6),
          CountUp(
            value: balance,
            builder: (_, v) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatMoney(v),
                style: displayStyle(42, weight: FontWeight.w600, color: c.onHero).copyWith(letterSpacing: -1),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(delta, style: TextStyle(fontSize: 13, color: c.onHeroMuted)),
          // La curva ocupa su propia franja de 56 px dentro del padding: no cruza ningún texto ni toca el borde de la tarjeta.
          if (series != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              height: 56,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Opacity(
                  opacity: 0.7,
                  child: DrawIn(
                    delay: const Duration(milliseconds: 250),
                    builder: (context, p) => DrawClip(
                      progress: p,
                      child: SeriesChart(values: series!, color: c.onHero, height: 48),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AvatarStack extends StatelessWidget {
  const _AvatarStack({required this.names});

  final List<String> names;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: 34 + (names.length - 1) * 24.0,
      height: 34,
      child: Stack(
        children: [
          for (final (i, name) in names.indexed)
            Positioned(
              left: i * 24.0,
              child: Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.category(i + 2),
                  shape: BoxShape.circle,
                  border: Border.all(color: c.surface, width: 2),
                ),
                child: Text(
                  name.isEmpty ? '?' : name[0].toUpperCase(),
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.cents, required this.color});

  final String label;
  final int cents;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: c.muted),
            ),
            CountUp(
              value: cents,
              builder: (_, v) => FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatMoney(v),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: color,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
