import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/charts/charts.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/page.dart';
import '../../core/ui/widgets.dart';
import '../../domain/logic/accounts.dart';
import '../../domain/logic/summary.dart';
import '../../providers/providers.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  int _range = 6;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accounts = ref.watch(accountsProvider).items;
    final categories = ref.watch(categoriesProvider).items;
    final movements = ref.watch(movementsProvider).items;
    final viewAccount = ref.watch(viewAccountProvider);
    final activeAccounts = accounts.where((a) => !a.archived).toList();

    final scoped = filterByAccount(movements, accounts, viewAccount?.id);
    final now = currentMonth();
    final months = [for (var i = _range - 1; i >= 0; i--) shiftMonth(now, -i)];
    final points = monthlyTotals(scoped, months);

    final income = points.fold<int>(0, (sum, p) => sum + p.income);
    final expense = points.fold<int>(0, (sum, p) => sum + p.expense);
    final saved = income - expense;
    final rate = income > 0 ? (saved / income * 100).round() : 0;

    final inRange = scoped.where((m) => months.contains(monthOf(m.date))).toList();
    final byCategory = expensesByCategory(inRange, categories);
    final totalSpent = expense == 0 ? 1 : expense;
    final hasData = points.any((p) => p.income > 0 || p.expense > 0);

    return PageScaffold(
      title: 'Estadísticas',
      subtitle: 'Últimos $_range meses${viewAccount != null ? ' · ${viewAccount.name}' : ''}',
      children: [
        Segmented<int>(
          value: _range,
          options: const [AppOption(3, '3 meses'), AppOption(6, '6 meses'), AppOption(12, '12 meses')],
          onChanged: (value) => setState(() => _range = value),
        ),
        if (activeAccounts.length > 1)
          AppSelect<String>(
            label: 'Cuenta',
            hideLabel: true,
            value: viewAccount?.id ?? AccountViewNotifier.all,
            options: [const AppOption(AccountViewNotifier.all, 'Todas las cuentas'), for (final a in activeAccounts) AppOption(a.id, a.name)],
            onChanged: (id) => ref.read(accountViewProvider.notifier).select(id),
          ),
        AppCard(
          child: Column(
            children: [
              _Line(label: 'Ingresos', value: '+${formatMoney(income)}', color: c.accent),
              const SizedBox(height: 10),
              _Line(label: 'Gastos', value: '−${formatMoney(expense)}', color: c.neg),
              Divider(height: 28, color: c.line),
              _Line(label: 'Ahorrado', value: formatSigned(saved), color: saved < 0 ? c.neg : c.ink, big: true),
              const SizedBox(height: 4),
              Align(alignment: Alignment.centerRight, child: Text(income > 0 ? '$rate % de tus ingresos' : 'Sin ingresos en este periodo', style: TextStyle(fontSize: 13, color: c.muted))),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Ingresos y gastos por mes'),
              const SizedBox(height: 16),
              if (!hasData)
                const EmptyState(icon: Icons.bar_chart, title: 'Sin datos en este periodo', text: 'Cuando registres movimientos verás aquí cómo evolucionan.')
              else ...[
                GroupedBarsChart(
                  groups: [for (final p in points) BarGroup(label: shortMonthName(p.month), first: p.income / 100, second: p.expense / 100)],
                  firstColor: c.accent,
                  secondColor: c.neg,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _Legend(color: c.accent, label: 'Ingresos'),
                    const SizedBox(width: 20),
                    _Legend(color: c.neg, label: 'Gastos'),
                  ],
                ),
              ],
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('En qué gastas'),
              const SizedBox(height: 14),
              if (byCategory.isEmpty)
                Text('Sin gastos en este periodo.', style: TextStyle(color: c.muted))
              else
                for (final row in byCategory)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CategoryDot(row.color),
                            const SizedBox(width: 10),
                            Expanded(child: Text(row.name, overflow: TextOverflow.ellipsis)),
                            Text('${(row.cents / totalSpent * 100).round()} %', style: TextStyle(color: c.muted)),
                            const SizedBox(width: 12),
                            Text(formatMoney(row.cents), style: const TextStyle(fontWeight: FontWeight.w600)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: (row.cents / totalSpent).clamp(0.0, 1.0),
                            minHeight: 6,
                            color: c.category(row.color),
                            backgroundColor: c.line,
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, required this.color, this.big = false});

  final String label;
  final String value;
  final Color color;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(child: Text(label, style: TextStyle(color: c.muted, fontSize: big ? 15 : 14))),
        Text(value, style: displayStyle(big ? 24 : 18, color: color)),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 13, color: context.colors.muted)),
        ],
      );
}
