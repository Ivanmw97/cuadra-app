import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/banks.dart';
import '../../core/errors.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/widgets.dart';
import '../../domain/logic/accounts.dart';
import '../../domain/models/account.dart';
import '../../providers/actions.dart';
import '../../providers/providers.dart';

Future<void> showAccountForm(BuildContext context, {Account? editing}) {
  return showAppSheet<void>(
    context,
    title: editing == null ? 'Nueva cuenta' : 'Editar cuenta',
    builder: (context) => AccountForm(editing: editing),
  );
}

class AccountForm extends ConsumerStatefulWidget {
  const AccountForm({super.key, this.editing});

  final Account? editing;

  @override
  ConsumerState<AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends ConsumerState<AccountForm> {
  final _name = TextEditingController();
  final _balance = TextEditingController();
  final _bankOther = TextEditingController();

  AccountKind _kind = AccountKind.checking;
  String _bankChoice = '';
  int _color = 0;
  String _icon = 'banco';
  bool _makeMain = false;
  bool _saving = false;
  bool _confirmingDelete = false;
  String? _moveTo;
  final _errors = <String, String>{};

  @override
  void initState() {
    super.initState();
    final account = widget.editing;
    if (account == null) {
      _color = ref.read(accountsProvider).items.length % 8;
      return;
    }
    final movements = ref.read(movementsProvider).items;
    final accounts = ref.read(accountsProvider).items;
    _name.text = account.name;
    _kind = account.kind;
    _balance.text = moneyInput(balanceOf(account, accounts, movements, upTo: today()));
    _color = account.color;
    _icon = account.icon ?? account.defaultIcon;
    final bank = account.bank;
    if (bank != null) {
      final known = banks.contains(bank);
      _bankChoice = known ? bank : otherBank;
      _bankOther.text = known ? '' : bank;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
    _bankOther.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final cents = _balance.text.trim().isEmpty ? 0 : parseSignedMoney(_balance.text);
    final bank = _kind == AccountKind.cash ? null : resolveBank(choice: _bankChoice, other: _bankOther.text);
    final errors = <String, String>{};
    if (_name.text.trim().isEmpty) errors['name'] = 'Escribe un nombre.';
    if (cents == null) errors['balance'] = 'Escribe un importe válido.';
    if (_bankChoice == otherBank && bank == null && _kind != AccountKind.cash) errors['bank'] = 'Escribe el nombre del banco.';
    setState(
      () => _errors
        ..clear()
        ..addAll(errors),
    );
    if (errors.isNotEmpty || cents == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final actions = ref.read(accountActionsProvider);
    final editing = widget.editing;

    setState(() => _saving = true);
    try {
      if (editing == null) {
        await actions.add(
          Account(
            id: '',
            name: _name.text.trim(),
            kind: _kind,
            initialCents: cents,
            color: _color,
            icon: _icon,
            bank: bank,
            initialSet: true,
          ),
        );
      } else {
        final accounts = ref.read(accountsProvider).items;
        final movements = ref.read(movementsProvider).items;
        final initial = initialFor(cents, editing, accounts, movements, today());
        await actions.update(
          editing.copyWith(
            name: _name.text.trim(),
            kind: _kind,
            color: _color,
            icon: () => _icon,
            bank: () => bank,
            initialCents: initial,
            initialSet: true,
          ),
        );
        if (_makeMain) await actions.setMain(editing.id);
      }
      showToast(messenger, editing == null ? 'Cuenta creada' : 'Cuenta actualizada');
      navigator.pop();
    } catch (error) {
      showToast(messenger, errorMessage(error));
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleArchive() async {
    final editing = widget.editing;
    if (editing == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    await ref.read(accountActionsProvider).update(editing.copyWith(archived: !editing.archived));
    showToast(messenger, editing.archived ? 'Cuenta reactivada' : 'Cuenta archivada');
    navigator.pop();
  }

  Future<void> _delete(List<Account> others, bool inUse) async {
    final editing = widget.editing;
    if (editing == null) return;
    if (!_confirmingDelete) {
      setState(() {
        _moveTo = others.firstOrNull?.id;
        _confirmingDelete = true;
      });
      return;
    }
    if (inUse && _moveTo == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(accountActionsProvider).remove(editing, moveToId: _moveTo);
      showToast(messenger, 'Cuenta borrada');
      navigator.pop();
    } catch (error) {
      showToast(messenger, errorMessage(error));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final editing = widget.editing;
    final accounts = ref.watch(accountsProvider).items;
    final movements = ref.watch(movementsProvider).items;
    final others = accounts.where((a) => a.id != editing?.id && !a.archived).toList();
    final inUse = editing != null && movements.any((m) => accountIdOf(m, accounts) == editing.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppField(
          controller: _name,
          label: 'Nombre',
          hint: 'Ej. Cuenta de ahorro',
          error: _errors['name'],
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 14),
        AppSelect<AccountKind>(
          label: 'Tipo',
          value: _kind,
          options: [for (final kind in AccountKind.values) AppOption(kind, kind.label)],
          onChanged: (kind) => setState(() => _kind = kind),
        ),
        if (_kind != AccountKind.cash) ...[
          const SizedBox(height: 14),
          AppSelect<String>(
            label: 'Banco',
            value: _bankChoice,
            options: [
              const AppOption('', 'Sin banco'),
              for (final bank in banks) AppOption(bank, bank),
              const AppOption(otherBank, 'Otro (escribirlo)'),
            ],
            onChanged: (value) => setState(() => _bankChoice = value),
          ),
          if (_bankChoice == otherBank) ...[
            const SizedBox(height: 14),
            AppField(controller: _bankOther, label: '¿Qué banco?', hint: 'Nombre del banco', error: _errors['bank']),
          ],
        ],
        const SizedBox(height: 14),
        AppField(
          controller: _balance,
          label: editing == null ? 'Saldo inicial (€)' : 'Saldo actual (€)',
          hint: '0,00',
          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
          error: _errors['balance'],
          helper: editing == null ? null : 'Si no cuadra con tu banco, cámbialo y se ajusta el saldo inicial.',
        ),
        const SizedBox(height: 16),
        const FieldLabel('Color'),
        ColorChoice(value: _color, onChanged: (value) => setState(() => _color = value)),
        const SizedBox(height: 16),
        const FieldLabel('Icono'),
        IconChoice(value: _icon, color: _color, onChanged: (value) => setState(() => _icon = value)),
        if (editing != null && !editing.main)
          CheckboxListTile(
            value: _makeMain,
            onChanged: (value) => setState(() => _makeMain = value ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('Es mi cuenta principal (la que se usa si no eliges otra).', style: TextStyle(fontSize: 14)),
          ),
        if (_confirmingDelete && editing != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: c.hover, borderRadius: BorderRadius.circular(12)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  inUse
                      ? 'Esta cuenta tiene movimientos. Elige a qué cuenta pasan; no se borra ninguno.'
                      : 'Se borrará la cuenta. No tiene movimientos.',
                ),
                if (inUse) ...[
                  const SizedBox(height: 12),
                  AppSelect<String>(
                    label: 'Pasar sus movimientos a',
                    value: _moveTo,
                    options: [for (final a in others) AppOption(a.id, a.name)],
                    onChanged: (id) => setState(() => _moveTo = id),
                  ),
                ],
                if (editing.initialCents != 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    'El saldo con el que empezó (${formatMoney(editing.initialCents)}) deja de contar en el total.',
                    style: TextStyle(fontSize: 12, color: c.muted),
                  ),
                ],
                if (editing.main) ...[
                  const SizedBox(height: 8),
                  Text('Era la principal: la cuenta elegida pasará a serlo.', style: TextStyle(fontSize: 12, color: c.muted)),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 22),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.end,
          children: [
            if (editing != null && accounts.length > 1)
              AppButton(
                label: _confirmingDelete ? 'Confirmar borrado' : 'Borrar',
                kind: ButtonKind.danger,
                icon: Icons.delete_outline,
                onPressed: _saving || (_confirmingDelete && inUse && _moveTo == null) ? null : () => _delete(others, inUse),
              ),
            if (editing != null && !editing.main)
              AppButton(
                label: editing.archived ? 'Reactivar' : 'Archivar',
                kind: ButtonKind.ghost,
                onPressed: _saving ? null : _toggleArchive,
              ),
            AppButton(label: 'Cancelar', kind: ButtonKind.ghost, onPressed: () => Navigator.of(context).pop()),
            AppButton(label: 'Guardar', onPressed: _save, loading: _saving),
          ],
        ),
      ],
    );
  }
}

Future<void> showTransferForm(BuildContext context) {
  return showAppSheet<void>(context, title: 'Traspasar dinero', builder: (context) => const _TransferForm());
}

class _TransferForm extends ConsumerStatefulWidget {
  const _TransferForm();

  @override
  ConsumerState<_TransferForm> createState() => _TransferFormState();
}

class _TransferFormState extends ConsumerState<_TransferForm> {
  final _amount = TextEditingController();
  String? _from;
  String? _to;
  String _date = today();
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final active = ref.read(accountsProvider).items.where((a) => !a.archived).toList();
    _from = active.firstOrNull?.id;
    _to = active.length > 1 ? active[1].id : null;
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final cents = parseMoney(_amount.text);
    final String? error = cents == null || cents <= 0
        ? 'Escribe un importe mayor que 0.'
        : _from == _to
        ? 'Elige dos cuentas distintas.'
        : null;
    setState(() => _error = error);
    final accounts = ref.read(accountsProvider).items;
    final from = accounts.where((a) => a.id == _from).firstOrNull;
    final to = accounts.where((a) => a.id == _to).firstOrNull;
    if (error != null || cents == null || from == null || to == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      final done = await ref.read(accountActionsProvider).transfer(from: from, to: to, cents: cents, date: _date);
      showToast(messenger, done ? 'Traspaso hecho' : 'No se pudo hacer el traspaso');
      if (done) navigator.pop();
    } catch (error) {
      showToast(messenger, errorMessage(error));
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final active = ref.watch(accountsProvider).items.where((a) => !a.archived).toList();
    final options = [for (final a in active) AppOption(a.id, a.name)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSelect<String>(label: 'Desde', value: _from, options: options, onChanged: (id) => setState(() => _from = id)),
        const SizedBox(height: 14),
        AppSelect<String>(label: 'A', value: _to, options: options, onChanged: (id) => setState(() => _to = id)),
        const SizedBox(height: 14),
        AppField(
          controller: _amount,
          label: 'Importe (€)',
          hint: '0,00',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          error: _error,
        ),
        const SizedBox(height: 14),
        DateField(label: 'Fecha', value: _date, onChanged: (date) => setState(() => _date = date)),
        const SizedBox(height: 10),
        Text(
          'No cuenta como ingreso ni como gasto: solo mueve el dinero de una cuenta a otra.',
          style: TextStyle(fontSize: 12, color: c.muted),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AppButton(label: 'Cancelar', kind: ButtonKind.ghost, onPressed: () => Navigator.of(context).pop()),
            const SizedBox(width: 8),
            AppButton(label: 'Traspasar', onPressed: _submit, loading: _saving),
          ],
        ),
      ],
    );
  }
}
