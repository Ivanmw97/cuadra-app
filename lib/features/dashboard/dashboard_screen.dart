import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/charts/charts.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/page.dart';
import '../../core/ui/widgets.dart';
import '../../domain/logic/accounts.dart';
import '../../domain/logic/budgets.dart';
import '../../domain/logic/summary.dart';
import '../../providers/providers.dart';
import '../transactions/movement_form.dart';
import '../transactions/movement_tile.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String _month = currentMonth();

  String _greeting(String name) {
    final hour = DateTime.now().hour;
    final salute = hour < 13 ? 'Buenos días' : hour < 21 ? 'Buenas tardes' : 'Buenas noches';
    final first = name.split(' ').first;
    return first.isEmpty ? salute : '$salute, $first';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accounts = ref.watch(accountsProvider).items;
    final categories = ref.watch(categoriesProvider).items;
    final budgets = ref.watch(budgetsProvider).items;
    final movements = ref.watch(movementsProvider).items;
    final viewAccount = ref.watch(viewAccountProvider);
    final activeAccounts = accounts.where((a) => !a.archived).toList();

    final isCurrentMonth = _month == currentMonth();
    final elapsedDays = isCurrentMonth ? int.parse(today().substring(8, 10)) : daysInMonth(_month);

    final accountMovements = filterByAccount(movements, accounts, viewAccount?.id);
    final monthMovements = inMonth(accountMovements, _month);
    final summary = totals(monthMovements);
    final hasData = monthMovements.isNotEmpty;

    final prevMonth = shiftMonth(_month, -1);
    final prevMovements = inMonth(accountMovements, prevMonth);

    final monthEnd = isCurrentMonth ? today() : '$_month-${daysInMonth(_month).toString().padLeft(2, '0')}';
    int balanceAt(String upTo) => viewAccount != null
        ? balanceOf(viewAccount, accounts, movements, upTo: upTo)
        : totalBalance(accounts, movements, upTo: upTo);
    final balanceNow = balanceAt(monthEnd);
    final openingBalance = balanceAt(addDays('$_month-01', -1));

    final projection = prevMovements.isNotEmpty
        ? projectedBalanceFromHistory(summary.balance, prevMovements, elapsedDays)
        : projectedBalance(summary.income, summary.expense, elapsedDays, _month);

    // Se compara con el mismo tramo del mes anterior para que sea justo a mitad de mes.
    int? balanceDiff;
    if (prevMovements.isNotEmpty) {
      final prevDay = math.min(elapsedDays, daysInMonth(prevMonth));
      balanceDiff = summary.balance - balanceSeries(accountMovements, prevMonth, prevDay)[prevDay - 1];
    }

    final series = balanceSeries(accountMovements, _month, elapsedDays).map((v) => (v + openingBalance) / 100).toList();
    final byCategory = expensesByCategory(monthMovements, categories);

    final incomeSeries = cumulativeByDay(monthMovements, income: true, days: elapsedDays);
    final expenseSeries = cumulativeByDay(monthMovements, income: false, days: elapsedDays);
    final rateSeries = [
      for (var i = 0; i < incomeSeries.length; i++) incomeSeries[i] > 0 ? (incomeSeries[i] - expenseSeries[i]) / incomeSeries[i] * 100 : 0.0,
    ];
    int count(bool income) => monthMovements.where((m) => m.isIncome == income && !isMovementOfMoney(m)).length;
    String plural(int n) => '$n ${n == 1 ? 'movimiento' : 'movimientos'}';

    final spent = spentByCategory(monthMovements);
    final budgetRows = [
      for (final b in budgets)
        (
          name: categories.where((cat) => cat.id == b.categoryId).firstOrNull?.name ?? 'Sin categoría',
          spent: spent[b.categoryId] ?? 0,
          limit: b.limitCents,
          status: budgetStatus(spent[b.categoryId] ?? 0, b.limitCents),
        ),
    ]..sort((a, b) => b.status.percent.compareTo(a.status.percent));

    final legendTotal = summary.expense == 0 ? 1 : summary.expense;
    final top = byCategory.take(5).toList();
    final rest = byCategory.skip(5).fold<int>(0, (sum, row) => sum + row.cents);
    final legend = [
      for (final row in top) (name: row.name, color: row.color, cents: row.cents),
      if (rest > 0) (name: 'Otros', color: 4, cents: rest),
    ];

    final name = ref.watch(displayNameProvider);
    final recent = monthMovements.take(7).toList();

    return PageScaffold(
      title: _greeting(name),
      subtitle: 'Resumen de ${monthName(_month)} ${_month.substring(0, 4)}${viewAccount != null ? ' · ${viewAccount.name}' : ''}',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showMovementForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo movimiento'),
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(alignment: Alignment.centerLeft, child: MonthPicker(month: _month, onChanged: (month) => setState(() => _month = month))),
            if (activeAccounts.length > 1) ...[
              const SizedBox(height: 10),
              AppSelect<String>(
                label: 'Cuenta',
                hideLabel: true,
                value: viewAccount?.id ?? AccountViewNotifier.all,
                options: [const AppOption(AccountViewNotifier.all, 'Todas las cuentas'), for (final a in activeAccounts) AppOption(a.id, a.name)],
                onChanged: (id) => ref.read(accountViewProvider.notifier).select(id),
              ),
            ],
          ],
        ),
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(viewAccount != null ? 'Saldo de ${viewAccount.name}' : 'Saldo disponible', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: c.muted)),
              const SizedBox(height: 8),
              Text(formatMoney(balanceNow), style: displayStyle(38, color: balanceNow < 0 ? c.neg : c.ink, height: 1.05)),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ToneChip('${formatSigned(summary.balance)} ${isCurrentMonth ? 'este mes' : 'ese mes'}', tone: summary.balance >= 0 ? Tone.good : Tone.bad),
                  if (balanceDiff != null) ToneChip('${formatSigned(balanceDiff)} que en ${monthName(prevMonth)}', tone: balanceDiff >= 0 ? Tone.good : Tone.bad),
                  if (isCurrentMonth && hasData) ToneChip('Fin de mes estimado: ${formatMoney(openingBalance + projection)}'),
                ],
              ),
              const SizedBox(height: 16),
              if (hasData)
                SeriesChart(values: series, color: c.accent, height: 190, showAxes: true)
              else
                const EmptyState(icon: Icons.bar_chart, title: 'Aún no hay movimientos este mes', text: 'Añade tu primer gasto o ingreso y aquí verás cómo evoluciona tu saldo.'),
            ],
          ),
        ),
        _KpiCard(label: 'Ingresos', value: '+${formatMoney(summary.income)}', valueColor: c.accent, hint: plural(count(true)), series: incomeSeries.map((v) => v / 100).toList(), color: c.accent),
        _KpiCard(label: 'Gastos', value: '−${formatMoney(summary.expense)}', valueColor: c.neg, hint: plural(count(false)), series: expenseSeries.map((v) => v / 100).toList(), color: c.neg),
        _KpiCard(
          label: 'Ahorro',
          value: summary.income > 0 ? '${summary.savingsRate} %' : '—',
          valueColor: c.ink,
          hint: 'de tus ingresos del mes',
          series: rateSeries,
          color: c.category(1),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Gasto por categoría'),
              const SizedBox(height: 14),
              if (byCategory.isEmpty)
                Text('Sin gastos este mes.', style: TextStyle(color: c.muted))
              else ...[
                Center(
                  child: DonutChart(
                    slices: [for (final row in byCategory) DonutSlice(row.cents.toDouble(), c.category(row.color))],
                    centerValue: formatMoney(summary.expense),
                    centerLabel: 'gastado',
                  ),
                ),
                const SizedBox(height: 18),
                for (final item in legend)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        CategoryDot(item.color),
                        const SizedBox(width: 10),
                        Expanded(child: Text(item.name, overflow: TextOverflow.ellipsis)),
                        Text('${(item.cents / legendTotal * 100).round()} %', style: TextStyle(color: c.muted)),
                        const SizedBox(width: 12),
                        SizedBox(width: 92, child: Text(formatMoney(item.cents), textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600))),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle('Presupuestos', action: 'Ver todos', onAction: () => context.go('/budgets')),
              const SizedBox(height: 12),
              if (budgetRows.isEmpty)
                Text('Crea un presupuesto para controlar lo que gastas en cada categoría.', style: TextStyle(color: c.muted))
              else
                for (final row in budgetRows.take(4))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(row.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600))),
                            Text('${formatMoney(row.spent)} / ${formatMoney(row.limit)}', style: TextStyle(color: c.muted, fontSize: 13)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        AppProgressBar(percent: row.status.percent.toDouble(), tone: _tone(row.status.tone)),
                        const SizedBox(height: 8),
                        ToneChip('${row.status.percent} % · ${row.status.label}', tone: _tone(row.status.tone)),
                      ],
                    ),
                  ),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle('Mis cuentas', action: 'Ver cuentas', onAction: () => context.go('/accounts')),
              const SizedBox(height: 10),
              for (final account in activeAccounts)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      IconBadge(icon: account.icon ?? account.defaultIcon, color: account.color, size: 34),
                      const SizedBox(width: 12),
                      Expanded(child: Text(account.name, overflow: TextOverflow.ellipsis)),
                      Text(formatMoney(balanceOf(account, accounts, movements, upTo: today())), style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
                child: SectionTitle('Últimos movimientos', action: 'Ver movimientos', onAction: () => context.go('/transactions')),
              ),
              if (recent.isEmpty)
                Padding(padding: const EdgeInsets.fromLTRB(18, 8, 18, 20), child: Text('Todavía no hay movimientos.', style: TextStyle(color: c.muted)))
              else
                for (var i = 0; i < recent.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: c.line),
                  MovementTile(movement: recent[i], categories: categories, accounts: accounts, onTap: () => showMovementForm(context, editing: recent[i])),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

Tone _tone(BudgetTone tone) => switch (tone) {
      BudgetTone.good => Tone.good,
      BudgetTone.warn => Tone.warn,
      BudgetTone.bad => Tone.bad,
    };

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.label, required this.value, required this.valueColor, required this.hint, required this.series, required this.color});

  final String label;
  final String value;
  final Color valueColor;
  final String hint;
  final List<double> series;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: c.muted)),
                const SizedBox(height: 6),
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: displayStyle(26, color: valueColor))),
                const SizedBox(height: 4),
                Text(hint, style: TextStyle(fontSize: 13, color: c.muted)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(width: 96, child: SeriesChart(values: series, color: color, height: 46)),
        ],
      ),
    );
  }
}
