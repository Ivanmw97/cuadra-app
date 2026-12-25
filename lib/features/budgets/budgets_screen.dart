import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/charts/charts.dart';
import '../../core/ui/icons.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/page.dart';
import '../../core/ui/widgets.dart';
import '../../domain/logic/budgets.dart';
import '../../domain/logic/summary.dart';
import '../../domain/models/budget.dart';
import '../../domain/models/category.dart';
import '../../domain/models/movement.dart';
import '../../providers/actions.dart';
import '../../providers/providers.dart';

Tone _tone(BudgetTone tone) => switch (tone) {
  BudgetTone.good => Tone.good,
  BudgetTone.warn => Tone.warn,
  BudgetTone.bad => Tone.bad,
};

class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key});

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  String _month = currentMonth();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final budgets = ref.watch(budgetsProvider).items;
    final categories = ref.watch(categoriesProvider).items;
    final movements = ref.watch(movementsProvider).items;
    final spent = spentByCategory(inMonth(movements, _month));

    final rows = [
      for (final b in budgets)
        (
          budget: b,
          category: categories.where((cat) => cat.id == b.categoryId).firstOrNull,
          spent: spent[b.categoryId] ?? 0,
          status: budgetStatus(spent[b.categoryId] ?? 0, b.limitCents),
        ),
    ]..sort((a, b) => b.status.percent.compareTo(a.status.percent));

    final planned = budgets.fold<int>(0, (sum, b) => sum + b.limitCents);
    final used = rows.fold<int>(0, (sum, r) => sum + r.spent);
    final available = planned - used;

    final percent = planned > 0 ? (used / planned * 100) : 0.0;
    final ringTone = percent >= 100 ? c.neg : (percent >= 80 ? c.warn : c.accent);

    return PageScaffold(
      title: 'Presupuestos',
      trailing: RoundButton(icon: Icons.add, tooltip: 'Nuevo presupuesto', primary: true, onTap: () => _openForm(context)),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: MonthPicker(month: _month, onChanged: (month) => setState(() => _month = month)),
        ),
        if (budgets.isNotEmpty)
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                ProgressRing(
                  percent: percent,
                  color: ringTone,
                  size: 120,
                  stroke: 12,
                  child: Text('${percent.round()} %', style: displayStyle(26, weight: FontWeight.w600)),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${formatMoney(used)} de ${formatMoney(planned)}',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        available >= 0 ? 'Quedan ${formatMoney(available)}' : 'Te has pasado ${formatMoney(-available)}',
                        style: TextStyle(fontSize: 13, color: available >= 0 ? c.muted : c.neg),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (budgets.isEmpty)
          const AppCard(
            child: EmptyState(
              icon: Icons.savings_outlined,
              title: 'Aún no tienes presupuestos',
              text: 'Ponle un límite mensual a una categoría y te avisamos cuando te acerques.',
            ),
          ),
        for (final row in rows)
          AppCard(
            onTap: () => _openForm(context, editing: row.budget),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(14)),
                      child: Icon(iconData(iconIdFor(row.category)), size: 20, color: c.accent),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        row.category?.name ?? 'Categoría borrada',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${formatMoney(row.spent)} / ${formatMoney(row.budget.limitCents)}',
                          style: TextStyle(
                            fontSize: 13,
                            color: row.status.remainingCents < 0 ? c.neg : c.muted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AppProgressBar(percent: row.status.percent.toDouble(), tone: _tone(row.status.tone)),
                if (row.status.tone != BudgetTone.good) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ToneChip(row.status.label, tone: _tone(row.status.tone)),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _openForm(BuildContext context, {Budget? editing}) {
    return showAppSheet<void>(
      context,
      title: editing == null ? 'Nuevo presupuesto' : 'Editar presupuesto',
      builder: (context) => _BudgetForm(editing: editing),
    );
  }
}

class _BudgetForm extends ConsumerStatefulWidget {
  const _BudgetForm({this.editing});

  final Budget? editing;

  @override
  ConsumerState<_BudgetForm> createState() => _BudgetFormState();
}

class _BudgetFormState extends ConsumerState<_BudgetForm> {
  final _limit = TextEditingController();
  String? _categoryId;
  String? _error;
  bool _saving = false;
  bool _confirmingDelete = false;

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    if (editing != null) {
      _categoryId = editing.categoryId;
      _limit.text = moneyInput(editing.limitCents);
    }
  }

  @override
  void dispose() {
    _limit.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final cents = parseMoney(_limit.text);
    final editing = widget.editing;
    final String? error = _categoryId == null
        ? 'Elige una categoría.'
        : cents == null || cents <= 0
        ? 'Escribe un límite mayor que 0.'
        : null;
    setState(() => _error = error);
    if (error != null || cents == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final actions = ref.read(budgetActionsProvider);
    setState(() => _saving = true);
    try {
      if (editing == null) {
        await actions.add(Budget(id: '', categoryId: _categoryId!, limitCents: cents));
      } else {
        await actions.update(editing.copyWith(limitCents: cents));
      }
      showToast(messenger, editing == null ? 'Presupuesto creado' : 'Presupuesto actualizado');
      navigator.pop();
    } catch (error) {
      showToast(messenger, errorMessage(error));
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final editing = widget.editing;
    if (editing == null) return;
    if (!_confirmingDelete) {
      setState(() => _confirmingDelete = true);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(budgetActionsProvider).remove(editing.id);
      showToast(messenger, 'Presupuesto borrado');
      navigator.pop();
    } catch (error) {
      showToast(messenger, errorMessage(error));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.editing;
    final budgets = ref.watch(budgetsProvider).items;
    final used = budgets.map((b) => b.categoryId).toSet();
    final available = ref
        .watch(categoriesProvider)
        .items
        .where((cat) => cat.type == MovementType.expense && (cat.id == editing?.categoryId || !used.contains(cat.id)))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (editing == null && available.isEmpty)
          const Padding(padding: EdgeInsets.only(bottom: 14), child: Text('Todas tus categorías de gasto ya tienen presupuesto.'))
        else
          AppSelect<String>(
            label: 'Categoría',
            value: _categoryId,
            error: _error != null && _categoryId == null ? _error : null,
            options: [for (final Category cat in available) AppOption(cat.id, cat.name)],
            onChanged: editing == null ? (id) => setState(() => _categoryId = id) : (_) {},
          ),
        const SizedBox(height: 14),
        AppField(
          controller: _limit,
          label: 'Límite mensual (€)',
          hint: '0,00',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          error: _categoryId != null ? _error : null,
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.end,
          children: [
            if (editing != null)
              AppButton(
                label: _confirmingDelete ? 'Confirmar borrado' : 'Borrar',
                kind: ButtonKind.danger,
                icon: Icons.delete_outline,
                onPressed: _saving ? null : _delete,
              ),
            AppButton(label: 'Cancelar', kind: ButtonKind.ghost, onPressed: () => Navigator.of(context).pop()),
            AppButton(label: 'Guardar', onPressed: _save, loading: _saving),
          ],
        ),
      ],
    );
  }
}
