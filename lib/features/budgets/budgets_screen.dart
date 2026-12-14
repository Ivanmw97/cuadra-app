import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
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

    return PageScaffold(
      title: 'Presupuestos',
      subtitle: 'Un límite mensual por categoría',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo presupuesto'),
      ),
      children: [
        Align(alignment: Alignment.centerLeft, child: MonthPicker(month: _month, onChanged: (month) => setState(() => _month = month))),
        if (budgets.isNotEmpty)
          AppCard(
            child: Row(
              children: [
                _Summary(label: 'Presupuestado', value: formatMoney(planned)),
                _Summary(label: 'Gastado', value: formatMoney(used)),
                _Summary(label: 'Disponible', value: formatSigned(available), color: available < 0 ? c.neg : c.accent),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CategoryDot(row.category?.color ?? 0),
                    const SizedBox(width: 10),
                    Expanded(child: Text(row.category?.name ?? 'Categoría borrada', overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16))),
                    ToneChip(row.status.label, tone: _tone(row.status.tone)),
                  ],
                ),
                const SizedBox(height: 14),
                Text(formatMoney(row.spent), style: displayStyle(24)),
                Text('de ${formatMoney(row.budget.limitCents)}', style: TextStyle(color: c.muted, fontSize: 13)),
                const SizedBox(height: 12),
                AppProgressBar(percent: row.status.percent.toDouble(), tone: _tone(row.status.tone)),
                const SizedBox(height: 8),
                Text(
                  row.status.remainingCents >= 0 ? 'Te quedan ${formatMoney(row.status.remainingCents)} (${row.status.percent} %)' : 'Te has pasado ${formatMoney(-row.status.remainingCents)} (${row.status.percent} %)',
                  style: TextStyle(color: row.status.remainingCents >= 0 ? c.muted : c.neg, fontSize: 13),
                ),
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

class _Summary extends StatelessWidget {
  const _Summary({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: c.muted)),
          const SizedBox(height: 4),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: displayStyle(18, color: color))),
        ],
      ),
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
          const Padding(
            padding: EdgeInsets.only(bottom: 14),
            child: Text('Todas tus categorías de gasto ya tienen presupuesto.'),
          )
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
            if (editing != null) AppButton(label: _confirmingDelete ? 'Confirmar borrado' : 'Borrar', kind: ButtonKind.danger, icon: Icons.delete_outline, onPressed: _saving ? null : _delete),
            AppButton(label: 'Cancelar', kind: ButtonKind.ghost, onPressed: () => Navigator.of(context).pop()),
            AppButton(label: 'Guardar', onPressed: _save, loading: _saving),
          ],
        ),
      ],
    );
  }
}
