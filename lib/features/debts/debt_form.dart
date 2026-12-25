import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/art/art_picker.dart';
import '../../core/art/art_specs.dart';
import '../../core/banks.dart';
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
import 'debt_art.dart';

Future<void> showDebtForm(BuildContext context, {Debt? editing, bool startAsCard = true}) {
  final title = editing != null
      ? 'Editar deuda'
      : startAsCard
      ? 'Nueva tarjeta'
      : 'Nuevo préstamo';
  return showAppSheet<void>(
    context,
    title: title,
    builder: (context) => DebtForm(editing: editing, startAsCard: startAsCard),
  );
}

class _PlanRow {
  final name = TextEditingController();
  final total = TextEditingController();
  final months = TextEditingController();
  final paid = TextEditingController();
  String? error;

  void dispose() {
    name.dispose();
    total.dispose();
    months.dispose();
    paid.dispose();
  }

  ({int total, int months, int paid})? parse() {
    final totalCents = parseMoney(total.text);
    final monthCount = int.tryParse(months.text.trim());
    final paidCount = paid.text.trim().isEmpty ? 0 : int.tryParse(paid.text.trim());
    if (totalCents == null || totalCents <= 0 || monthCount == null || monthCount < 1 || monthCount > 120) return null;
    if (paidCount == null || paidCount < 0 || paidCount >= monthCount) return null;
    return (total: totalCents, months: monthCount, paid: paidCount);
  }
}

class DebtForm extends ConsumerStatefulWidget {
  const DebtForm({super.key, this.editing, this.startAsCard = true});

  final Debt? editing;
  final bool startAsCard;

  @override
  ConsumerState<DebtForm> createState() => _DebtFormState();
}

class _DebtFormState extends ConsumerState<DebtForm> {
  final _name = TextEditingController();
  final _balance = TextEditingController();
  final _limit = TextEditingController();
  final _apr = TextEditingController();
  final _minPayment = TextEditingController();
  final _dueDay = TextEditingController();
  final _lenderOther = TextEditingController();
  final _received = TextEditingController();
  final _rows = <_PlanRow>[];

  late DebtKind _kind;
  String _skin = '';
  String _icon = 'banco';
  String _lender = banks.first;
  String? _accountId;
  bool _receive = true;
  bool _hasPlans = false;
  bool _saving = false;
  bool _confirmingDelete = false;
  final _errors = <String, String>{};

  Debt? get _editing => widget.editing;

  @override
  void initState() {
    super.initState();
    final debt = _editing;
    if (debt == null) {
      _kind = widget.startAsCard ? DebtKind.card : DebtKind.loan;
      _skin = _kind == DebtKind.card
          ? artSpecs[ArtSet.card]!.first.id
          : artSpecs[ArtSet.loan]![ref.read(debtsProvider).items.length % 8].id;
      return;
    }
    _kind = debt.kind;
    _skin = debtSkinId(debt);
    _icon = debt.icon ?? (debt.kind == DebtKind.other ? 'familia' : 'banco');
    _accountId = debt.accountId;
    final lender = debt.lender;
    if (lender != null) {
      final known = banks.contains(lender);
      _lender = known ? lender : otherBank;
      _lenderOther.text = known ? '' : lender;
    }
    _name.text = debt.name;
    _balance.text = debt.balanceCents > 0 ? moneyInput(debt.balanceCents) : '';
    _limit.text = debt.limitCents > 0 ? moneyInput(debt.limitCents) : '';
    _apr.text = debt.aprPercent > 0 ? debt.aprPercent.toString().replaceAll('.', ',') : '';
    _minPayment.text = debt.minPaymentCents > 0 ? moneyInput(debt.minPaymentCents) : '';
    _dueDay.text = debt.dueDay > 0 ? '${debt.dueDay}' : '';
    final closed = debt.closedThrough ?? shiftMonth(currentMonth(), -1);
    for (final plan in (debt.plans ?? const <FinancingPlan>[]).where((p) => p.source == null)) {
      _rows.add(
        _PlanRow()
          ..name.text = plan.name
          ..total.text = moneyInput(plan.totalCents)
          ..months.text = '${plan.months}'
          ..paid.text = '${planPaidCount(plan, closed)}',
      );
    }
    _hasPlans = _rows.isNotEmpty;
  }

  @override
  void dispose() {
    for (final c in [_name, _balance, _limit, _apr, _minPayment, _dueDay, _lenderOther, _received]) {
      c.dispose();
    }
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  int? _optionalMoney(String text) => text.trim().isEmpty ? 0 : parseMoney(text);

  Future<void> _save() async {
    final isCard = _kind == DebtKind.card;
    final balance = isCard ? 0 : parseMoney(_balance.text);
    final limit = isCard ? _optionalMoney(_limit.text) : 0;
    final min = isCard ? 0 : _optionalMoney(_minPayment.text);
    final apr = !isCard && _apr.text.trim().isNotEmpty ? double.tryParse(_apr.text.replaceAll(',', '.')) : 0.0;
    final day = _dueDay.text.trim().isEmpty ? 0 : int.tryParse(_dueDay.text.trim());
    final errors = <String, String>{};
    if (_name.text.trim().isEmpty) errors['name'] = 'Ponle un nombre.';
    if (balance == null) errors['balance'] = 'Escribe un importe válido.';
    if (limit == null) errors['limit'] = 'Escribe un importe válido.';
    if (min == null) errors['min'] = 'Escribe un importe válido.';
    if (apr == null || apr < 0 || apr > 100) errors['apr'] = 'Entre 0 y 100.';
    if (day == null || day < 0 || day > 31) errors['day'] = 'Un día entre 1 y 31.';

    var plansError = false;
    final activeRows = isCard && _hasPlans ? _rows : <_PlanRow>[];
    for (final row in activeRows) {
      row.error = row.parse() == null ? 'Revisa el importe, los pagos totales y los ya pagados (menos que el total).' : null;
      plansError = plansError || row.error != null;
    }
    final grants = _kind == DebtKind.loan && _editing == null && _receive;
    final receivedCents = grants ? (_received.text.trim().isEmpty ? balance : parseMoney(_received.text)) : 0;
    if (grants && (receivedCents == null || receivedCents <= 0)) errors['received'] = 'Escribe el importe que te han ingresado.';

    setState(() {
      _errors
        ..clear()
        ..addAll(errors);
    });
    if (errors.isNotEmpty || plansError || balance == null || limit == null || min == null || apr == null || day == null) return;

    final closed = _editing?.closedThrough ?? shiftMonth(currentMonth(), -1);
    final lender = _kind == DebtKind.loan ? resolveBank(choice: _lender, other: _lenderOther.text) : null;

    List<FinancingPlan>? plans;
    var balanceCents = balance;
    if (isCard) {
      final next = shiftMonth(closed, 1);
      final manual = [
        for (final row in activeRows)
          if (row.parse() case final parsed?)
            FinancingPlan(
              id: '${DateTime.now().microsecondsSinceEpoch}-${activeRows.indexOf(row)}',
              name: row.name.text.trim().isEmpty ? 'Financiación' : row.name.text.trim(),
              totalCents: parsed.total,
              months: parsed.months,
              startMonth: shiftMonth(next, -parsed.paid),
            ),
      ];
      plans = [...(_editing?.plans ?? const <FinancingPlan>[]).where((p) => p.source != null), ...manual];
      balanceCents = plansBalance(plans, closed);
    }

    final base = _editing?.toMap() ?? <String, Object?>{};
    base
      ..remove('lender')
      ..remove('accountId');
    final data = <String, Object?>{
      ...base,
      'name': _name.text.trim(),
      'kind': _kind.name,
      'balanceCents': balanceCents,
      'limitCents': limit,
      'aprPercent': apr,
      'minPaymentCents': isCard ? 0 : min,
      'dueDay': day,
      'closedThrough': closed,
      'skin': _skin,
      if (!isCard) 'icon': _icon,
      'lender': ?lender,
      'accountId': ?_accountId,
      if (plans != null) 'plans': plans.map((p) => p.toMap()).toList(),
    };
    final debt = Debt.fromMap(_editing?.id ?? '', data);

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final actions = ref.read(debtActionsProvider);
    setState(() => _saving = true);
    try {
      if (_editing != null) {
        await actions.update(debt);
      } else if (grants) {
        await actions.addLoan(debt, receivedCents: receivedCents);
      } else {
        await actions.add(debt);
      }
      showToast(messenger, 'Deuda guardada');
      navigator.pop();
    } catch (error) {
      showToast(messenger, errorMessage(error));
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (!_confirmingDelete) {
      setState(() => _confirmingDelete = true);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(debtActionsProvider).remove(_editing!.id);
      showToast(messenger, 'Deuda borrada');
      navigator.pop();
    } catch (error) {
      showToast(messenger, errorMessage(error));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isCard = _kind == DebtKind.card;
    final accounts = ref.watch(accountsProvider).items.where((a) => !a.archived).toList();
    const gap = SizedBox(height: 14);
    Widget money(TextEditingController controller, String label, String key, {String hint = '0,00'}) => AppField(
      controller: controller,
      label: label,
      hint: hint,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      error: _errors[key],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!isCard) ...[
          Segmented<DebtKind>(
            value: _kind,
            options: const [AppOption(DebtKind.loan, 'Préstamo'), AppOption(DebtKind.other, 'Otra deuda')],
            onChanged: (kind) => setState(() {
              _kind = kind;
              if (_editing == null) _icon = kind == DebtKind.other ? 'familia' : 'banco';
            }),
          ),
          gap,
        ],
        AppField(
          controller: _name,
          label: 'Nombre',
          hint: isCard ? 'Ej. Visa del banco' : 'Ej. Préstamo del coche',
          textCapitalization: TextCapitalization.sentences,
          error: _errors['name'],
        ),
        gap,
        FieldLabel(isCard ? 'Diseño de la tarjeta' : 'Banner'),
        ArtPicker(set: isCard ? ArtSet.card : ArtSet.loan, value: _skin, onChanged: (id) => setState(() => _skin = id)),
        if (!isCard) ...[
          gap,
          const FieldLabel('Icono'),
          IconChoice(value: _icon, color: 0, onChanged: (id) => setState(() => _icon = id)),
          gap,
          AppSelect<String>(
            label: '¿De dónde viene?',
            value: _lender,
            options: [for (final b in banks) AppOption(b, b), const AppOption(otherBank, 'Otro (escribirlo)')],
            onChanged: (value) => setState(() => _lender = value),
          ),
          if (_lender == otherBank) ...[
            const SizedBox(height: 10),
            AppField(controller: _lenderOther, label: 'Entidad o persona', textCapitalization: TextCapitalization.words),
          ],
          gap,
          money(_balance, 'Importe pendiente (€)', 'balance'),
          gap,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppField(
                  controller: _apr,
                  label: 'TAE (%)',
                  hint: '0',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  error: _errors['apr'],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: money(_minPayment, 'Pago fijo al mes (€)', 'min', hint: 'Opcional')),
            ],
          ),
          if (_editing == null && _kind == DebtKind.loan) ...[
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _receive,
              onChanged: (value) => setState(() => _receive = value),
              title: const Text('El dinero ha entrado en mi cuenta', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              subtitle: Text('Se registra como ingreso.', style: TextStyle(fontSize: 12, color: c.muted)),
            ),
            if (_receive) money(_received, 'Importe recibido (€)', 'received', hint: 'Igual al pendiente'),
          ],
        ] else ...[
          gap,
          money(_limit, 'Límite de la tarjeta (€)', 'limit', hint: 'Opcional'),
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _hasPlans,
            onChanged: (value) => setState(() {
              _hasPlans = value;
              if (value && _rows.isEmpty) _rows.add(_PlanRow());
            }),
            title: const Text('¿Tienes algo financiado en esta tarjeta?', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          ),
          if (_hasPlans) ...[
            for (var i = 0; i < _rows.length; i++) _planRow(i),
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: 'Añadir financiación',
                kind: ButtonKind.secondary,
                icon: Icons.add,
                onPressed: () => setState(() => _rows.add(_PlanRow())),
              ),
            ),
          ],
        ],
        gap,
        AppField(
          controller: _dueDay,
          label: isCard ? 'Día del mes en que se cobra la tarjeta (1-31)' : 'Día de cobro (1-31)',
          hint: 'Opcional',
          keyboardType: TextInputType.number,
          error: _errors['day'],
        ),
        if (accounts.length > 1) ...[
          gap,
          AppSelect<String>(
            label: isCard ? 'Cuenta de la que se cobra' : 'Cuenta del préstamo',
            value: _accountId ?? accounts.firstWhere((a) => a.main, orElse: () => accounts.first).id,
            options: [for (final a in accounts) AppOption(a.id, a.name)],
            onChanged: (id) => setState(() => _accountId = id),
          ),
        ],
        const SizedBox(height: 22),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.end,
          children: [
            if (_editing != null)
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

  Widget _planRow(int index) {
    final row = _rows[index];
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppField(controller: row.name, label: 'Concepto', hint: 'Ej. Móvil nuevo', textCapitalization: TextCapitalization.sentences),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppField(
                  controller: row.total,
                  label: 'Importe total (€)',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppField(controller: row.months, label: 'Nº de pagos', keyboardType: TextInputType.number),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppField(controller: row.paid, label: 'Ya pagados', hint: '0', keyboardType: TextInputType.number),
              ),
            ],
          ),
          if (row.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(row.error!, style: TextStyle(fontSize: 12, color: c.neg)),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(() => _rows.removeAt(index).dispose()),
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Quitar'),
            ),
          ),
        ],
      ),
    );
  }
}
