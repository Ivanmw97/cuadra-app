import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/widgets.dart';
import '../../domain/logic/statements.dart';
import '../../domain/models/debt.dart';
import '../../providers/finance_actions.dart';
import '../../providers/providers.dart';

Future<void> showFinanceSheet(BuildContext context, Debt debt, Statement statement) => showAppSheet<void>(
  context,
  title: 'Financiar gastos',
  builder: (context) => _FinanceForm(debt: debt, statement: statement),
);

Future<void> showPaymentSheet(BuildContext context, Debt debt) => showAppSheet<void>(
  context,
  title: 'Registrar pago',
  builder: (context) => _PaymentForm(debt: debt),
);

class _FinanceForm extends ConsumerStatefulWidget {
  const _FinanceForm({required this.debt, required this.statement});

  final Debt debt;
  final Statement statement;

  @override
  ConsumerState<_FinanceForm> createState() => _FinanceFormState();
}

class _FinanceFormState extends ConsumerState<_FinanceForm> {
  final _amount = TextEditingController();
  final _months = TextEditingController(text: '3');
  String? _amountError;
  String? _monthsError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final current = widget.debt.plans?.where((p) => p.source == widget.statement.month).firstOrNull;
    if (current != null) {
      _amount.text = moneyInput(current.totalCents);
      _months.text = '${current.months}';
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _months.dispose();
    super.dispose();
  }

  int? get _cents => _amount.text.trim().isEmpty ? 0 : parseMoney(_amount.text);

  int? get _monthCount {
    final value = int.tryParse(_months.text.trim());
    return value != null && value >= 1 && value <= 120 ? value : null;
  }

  Statement? get _preview {
    final cents = _cents;
    final months = _monthCount;
    if (cents == null || months == null || cents > widget.statement.spent) return null;
    final actions = ref.read(debtActionsProvider);
    final next = Debt.fromMap(widget.debt.id, {
      ...widget.debt.toMap(),
      'plans': actions.plansWithFinance(widget.debt, widget.statement.month, cents, months).map((p) => p.toMap()).toList(),
    });
    return statementsFor(next, ref.read(movementsProvider).items, today()).where((s) => s.month == widget.statement.month).firstOrNull;
  }

  Future<void> _save() async {
    final cents = _cents;
    final months = _monthCount;
    setState(() {
      _amountError = cents == null || cents < 0
          ? 'Escribe un importe válido.'
          : cents > widget.statement.spent
          ? 'No puedes financiar más de lo gastado.'
          : null;
      _monthsError = months == null ? 'Entre 1 y 120 pagos.' : null;
    });
    if (_amountError != null || _monthsError != null || cents == null || months == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(debtActionsProvider).finance(widget.debt, widget.statement.month, cents, months);
      showToast(messenger, 'Financiación guardada');
      navigator.pop();
    } catch (error) {
      showToast(messenger, errorMessage(error));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final preview = _preview;
    final cents = _cents ?? 0;
    final months = _monthCount ?? 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Gastos de ${monthName(widget.statement.month)}: ${formatMoney(widget.statement.spent)}. Lo que financies no se cobra ese día: pasa a la deuda y lo pagas en cuotas.',
          style: TextStyle(fontSize: 13, color: c.muted, height: 1.45),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppField(
                controller: _amount,
                label: 'Importe a financiar (€)',
                hint: '0,00',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                error: _amountError,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppField(
                controller: _months,
                label: 'En cuántos pagos',
                keyboardType: TextInputType.number,
                error: _monthsError,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            AppButton(label: 'Nada', kind: ButtonKind.ghost, onPressed: () => setState(() => _amount.clear())),
            AppButton(
              label: 'Todo',
              kind: ButtonKind.ghost,
              onPressed: () => setState(() => _amount.text = moneyInput(widget.statement.spent)),
            ),
          ],
        ),
        if (preview != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(16)),
            child: Text(
              'Se cobrarán ${formatMoney(preview.toPay)} el ${shortDate(preview.chargeOn)} y tu deuda financiada será de ${formatMoney(preview.balanceAfter)}.'
              '${cents > 0 ? ' Después pagarás ${formatMoney(cents ~/ months)} al mes.' : ''}',
              style: const TextStyle(fontSize: 13, height: 1.5),
            ),
          ),
        ],
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AppButton(label: 'Cancelar', kind: ButtonKind.ghost, onPressed: () => Navigator.of(context).pop()),
            const SizedBox(width: 8),
            AppButton(label: 'Guardar', onPressed: _save, loading: _saving),
          ],
        ),
      ],
    );
  }
}

class _PaymentForm extends ConsumerStatefulWidget {
  const _PaymentForm({required this.debt});

  final Debt debt;

  @override
  ConsumerState<_PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends ConsumerState<_PaymentForm> {
  final _amount = TextEditingController();
  bool _record = true;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final cents = parseMoney(_amount.text);
    final error = cents == null || cents <= 0
        ? 'Escribe un importe mayor que 0.'
        : cents > widget.debt.balanceCents
        ? 'Es más de lo que debes.'
        : null;
    setState(() => _error = error);
    if (error != null || cents == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(debtActionsProvider).pay(widget.debt, cents, recordExpense: _record);
      showToast(messenger, 'Pago registrado');
      navigator.pop();
    } catch (error) {
      showToast(messenger, errorMessage(error));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Pendiente: ${formatMoney(widget.debt.balanceCents)}', style: TextStyle(fontSize: 13, color: c.muted)),
        const SizedBox(height: 14),
        AppField(
          controller: _amount,
          label: 'Importe pagado (€)',
          hint: '0,00',
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          error: _error,
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _record,
          onChanged: (value) => setState(() => _record = value),
          title: const Text('Registrarlo también como gasto', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          subtitle: Text('Se descuenta de tu saldo del mes, en la categoría Deudas.', style: TextStyle(fontSize: 12, color: c.muted)),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AppButton(label: 'Cancelar', kind: ButtonKind.ghost, onPressed: () => Navigator.of(context).pop()),
            const SizedBox(width: 8),
            AppButton(label: 'Registrar', onPressed: _save, loading: _saving),
          ],
        ),
      ],
    );
  }
}
