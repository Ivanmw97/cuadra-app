import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/widgets.dart';
import '../../domain/models/movement.dart';
import '../../providers/actions.dart';
import '../../providers/providers.dart';

Future<void> showMovementForm(BuildContext context, {Movement? editing, MovementType initialType = MovementType.expense}) {
  return showAppSheet<void>(
    context,
    title: editing == null ? 'Nuevo movimiento' : 'Editar movimiento',
    builder: (context) => MovementForm(editing: editing, initialType: initialType),
  );
}

class MovementForm extends ConsumerStatefulWidget {
  const MovementForm({super.key, this.editing, this.initialType = MovementType.expense});

  final Movement? editing;
  final MovementType initialType;

  @override
  ConsumerState<MovementForm> createState() => _MovementFormState();
}

class _MovementFormState extends ConsumerState<MovementForm> {
  final _amount = TextEditingController();
  final _description = TextEditingController();

  late MovementType _type = widget.editing?.type ?? widget.initialType;
  late String _date = widget.editing?.date ?? today();
  String? _categoryId;
  String? _accountId;
  bool _saving = false;
  bool _confirmingDelete = false;
  final _errors = <String, String>{};

  Movement? get _editing => widget.editing;

  @override
  void initState() {
    super.initState();
    final editing = _editing;
    if (editing != null) {
      _amount.text = moneyInput(editing.amountCents);
      _description.text = editing.description;
      _categoryId = editing.categoryId;
      _accountId = editing.accountId;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  String? _resolvedAccount() {
    final accounts = ref.read(accountsProvider).items;
    bool valid(String? id) => id != null && accounts.any((a) => a.id == id && !a.archived);
    if (valid(_accountId)) return _accountId;
    final last = ref.read(lastAccountProvider);
    if (valid(last)) return last;
    return ref.read(mainAccountIdProvider);
  }

  Future<void> _submit() async {
    final cents = parseMoney(_amount.text);
    final categories = ref.read(categoriesProvider).items.where((c) => c.type == _type).toList();
    final categoryId = categories.any((c) => c.id == _categoryId) ? _categoryId : categories.firstOrNull?.id;

    final errors = <String, String>{};
    if (cents == null || cents <= 0) errors['amount'] = 'Escribe un importe mayor que 0.';
    if (_description.text.trim().isEmpty) errors['description'] = 'Añade una descripción.';
    if (categoryId == null) errors['category'] = 'Crea una categoría en Ajustes primero.';
    setState(() => _errors
      ..clear()
      ..addAll(errors));
    if (errors.isNotEmpty || cents == null || categoryId == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final main = ref.read(mainAccountIdProvider);
    final selected = _resolvedAccount();
    // Solo se guarda la cuenta cuando no es la principal, para no marcar movimientos que ya caen ahí por defecto.
    final accountId = selected != null && selected != main ? selected : null;
    final actions = ref.read(movementActionsProvider);

    setState(() => _saving = true);
    try {
      final editing = _editing;
      if (editing == null) {
        await actions.add(Movement(
          id: '',
          type: _type,
          description: _description.text.trim(),
          categoryId: categoryId,
          amountCents: cents,
          date: _date,
          accountId: accountId,
        ));
      } else {
        await actions.update(editing.copyWith(
          type: _type,
          description: _description.text.trim(),
          categoryId: categoryId,
          amountCents: cents,
          date: _date,
          accountId: editing.cardId != null ? () => editing.accountId : () => accountId,
        ));
      }
      if (selected != null) await ref.read(lastAccountProvider.notifier).remember(selected);
      showToast(messenger, editing == null ? 'Movimiento añadido' : 'Movimiento guardado');
      navigator.pop();
    } catch (error) {
      showToast(messenger, errorMessage(error));
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final editing = _editing;
    if (editing == null) return;
    if (!_confirmingDelete) {
      setState(() => _confirmingDelete = true);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final actions = ref.read(movementActionsProvider);
    final removed = await actions.remove(editing.id);
    showToast(
      messenger,
      'Movimiento borrado',
      actionLabel: actions.canRestore(removed) ? 'Deshacer' : null,
      onAction: actions.canRestore(removed) ? () => actions.restore(removed) : null,
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final editing = _editing;
    final linked = editing?.isLinked ?? false;
    final categories = ref.watch(categoriesProvider).items.where((cat) => cat.type == _type).toList();
    final categoryId = categories.any((cat) => cat.id == _categoryId) ? _categoryId : categories.firstOrNull?.id;
    final accounts = ref.watch(accountsProvider).items;
    final selectable = accounts.where((a) => !a.archived || a.id == _accountId).toList();
    final showAccount = selectable.length > 1 && editing?.cardId == null && !linked;
    final account = _resolvedAccount();

    String? note;
    if (editing?.transferId != null) {
      note = 'Este movimiento es un traspaso y existe en dos cuentas. Para cambiarlo, bórralo y créalo de nuevo; se borran los dos a la vez.';
    } else if (editing?.loanOf != null) {
      note = 'Este movimiento es el dinero de un préstamo al entrar en tu cuenta. Para cambiarlo, bórralo y créalo de nuevo.';
    } else if (editing?.spaceId != null) {
      note = editing?.spaceExpenseId != null
          ? 'Este gasto es de un espacio compartido. Para cambiarlo, edítalo desde la web; aquí se actualiza solo. Si lo borras, solo se quita de tu cuenta.'
          : 'Este movimiento viene de saldar un espacio compartido. Para cambiarlo, bórralo y créalo de nuevo.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (note != null)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: c.hover, borderRadius: BorderRadius.circular(12)),
            child: Text(note, style: TextStyle(color: c.muted, fontSize: 14)),
          )
        else ...[
          Segmented<MovementType>(
            value: _type,
            options: const [AppOption(MovementType.expense, 'Gasto'), AppOption(MovementType.income, 'Ingreso')],
            onChanged: (type) => setState(() => _type = type),
          ),
          const SizedBox(height: 16),
          AppField(
            controller: _amount,
            label: 'Importe (€)',
            hint: '0,00',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            error: _errors['amount'],
            autofocus: editing == null,
          ),
          const SizedBox(height: 14),
          AppField(
            controller: _description,
            label: 'Descripción',
            hint: 'Ej. Compra semanal',
            error: _errors['description'],
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 14),
          const FieldLabel('Categoría'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in categories)
                _CategoryPill(
                  label: category.name,
                  selected: category.id == categoryId,
                  onTap: () => setState(() => _categoryId = category.id),
                ),
            ],
          ),
          if (_errors['category'] != null)
            Padding(padding: const EdgeInsets.only(top: 6), child: Text(_errors['category']!, style: TextStyle(fontSize: 12, color: c.neg))),
          if (showAccount) ...[
            const SizedBox(height: 14),
            AppSelect<String>(
              label: _type == MovementType.income ? 'Ingresar en' : 'Pagar desde',
              value: account,
              options: [for (final a in selectable) AppOption(a.id, a.name)],
              onChanged: (id) => setState(() => _accountId = id),
            ),
          ],
          const SizedBox(height: 14),
          DateField(label: 'Fecha', value: _date, onChanged: (date) => setState(() => _date = date)),
        ],
        const SizedBox(height: 22),
        Row(
          children: [
            if (editing != null)
              AppButton(
                label: _confirmingDelete ? 'Confirmar borrado' : 'Borrar',
                kind: ButtonKind.danger,
                icon: Icons.delete_outline,
                onPressed: _delete,
              ),
            const Spacer(),
            AppButton(label: 'Cancelar', kind: ButtonKind.ghost, onPressed: () => Navigator.of(context).pop()),
            if (!linked) ...[
              const SizedBox(width: 8),
              AppButton(label: editing == null ? 'Añadir' : 'Guardar', onPressed: _submit, loading: _saving),
            ],
          ],
        ),
      ],
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? c.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: selected ? c.accent : c.line),
        ),
        child: Text(label, style: displayStyle(13, weight: FontWeight.w500, color: selected ? c.accent : c.muted)),
      ),
    );
  }
}
