import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/art/art_picker.dart';
import '../../core/art/art_specs.dart';
import '../../core/errors.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/widgets.dart';
import '../../domain/models/goal.dart';
import '../../providers/finance_actions.dart';
import '../../providers/providers.dart';

Future<void> showGoalForm(BuildContext context, {Goal? editing}) => showAppSheet<void>(
  context,
  title: editing == null ? 'Nueva meta de ahorro' : 'Editar meta',
  builder: (context) => _GoalForm(editing: editing),
);

Future<void> showGoalMove(BuildContext context, Goal goal, {required bool deposit}) => showAppSheet<void>(
  context,
  title: '${deposit ? 'Aportar a' : 'Retirar de'} ${goal.name}',
  builder: (context) => _GoalMove(goal: goal, deposit: deposit),
);

class _GoalForm extends ConsumerStatefulWidget {
  const _GoalForm({this.editing});

  final Goal? editing;

  @override
  ConsumerState<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends ConsumerState<_GoalForm> {
  final _name = TextEditingController();
  final _target = TextEditingController();
  final _initial = TextEditingController();
  final _monthly = TextEditingController();
  final _day = TextEditingController();
  String _skin = artSpecs[ArtSet.goal]!.first.id;
  String _icon = 'hucha';
  bool _saving = false;
  bool _confirmingDelete = false;
  final _errors = <String, String>{};

  @override
  void initState() {
    super.initState();
    final goal = widget.editing;
    if (goal == null) {
      _skin = artSpecs[ArtSet.goal]![ref.read(goalsProvider).items.length % 8].id;
      return;
    }
    _name.text = goal.name;
    _target.text = moneyInput(goal.targetCents);
    _skin = goal.skin ?? artByKey(ArtSet.goal, goal.id).id;
    _icon = goal.icon ?? 'hucha';
    if (goal.monthlyCents != null && goal.monthlyCents! > 0) _monthly.text = moneyInput(goal.monthlyCents!);
    if (goal.contribDay != null && goal.contribDay! > 0) _day.text = '${goal.contribDay}';
  }

  @override
  void dispose() {
    for (final c in [_name, _target, _initial, _monthly, _day]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final target = parseMoney(_target.text);
    final initial = _initial.text.trim().isEmpty ? 0 : parseMoney(_initial.text);
    final monthly = _monthly.text.trim().isEmpty ? 0 : parseMoney(_monthly.text);
    final day = _day.text.trim().isEmpty ? 0 : int.tryParse(_day.text.trim());
    final errors = <String, String>{};
    if (_name.text.trim().isEmpty) errors['name'] = 'Ponle un nombre.';
    if (target == null || target <= 0) errors['target'] = 'Escribe un objetivo mayor que 0.';
    if (initial == null) errors['initial'] = 'Escribe un importe válido.';
    if (monthly == null) errors['monthly'] = 'Escribe un importe válido.';
    if (day == null || day < 0 || day > 31) errors['day'] = 'Un día entre 1 y 31.';
    setState(
      () => _errors
        ..clear()
        ..addAll(errors),
    );
    if (errors.isNotEmpty || target == null || initial == null || monthly == null || day == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final actions = ref.read(goalActionsProvider);
    final editing = widget.editing;
    final goal = Goal(
      id: editing?.id ?? '',
      name: _name.text.trim(),
      targetCents: target,
      savedCents: editing?.savedCents ?? initial,
      color: editing?.color ?? ref.read(goalsProvider).items.length % 8,
      monthlyCents: monthly > 0 ? monthly : null,
      contribDay: monthly > 0 && day > 0 ? day : null,
      closedThrough: editing?.closedThrough,
      skin: _skin,
      icon: _icon,
    );
    setState(() => _saving = true);
    try {
      if (editing == null) {
        await actions.add(goal);
      } else {
        await actions.update(goal);
      }
      showToast(messenger, 'Meta guardada');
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
      await ref.read(goalActionsProvider).remove(widget.editing!.id);
      showToast(messenger, 'Meta borrada');
      navigator.pop();
    } catch (error) {
      showToast(messenger, errorMessage(error));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const gap = SizedBox(height: 14);
    const decimal = TextInputType.numberWithOptions(decimal: true);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppField(
          controller: _name,
          label: 'Nombre',
          hint: 'Ej. Viaje a Japón',
          textCapitalization: TextCapitalization.sentences,
          error: _errors['name'],
        ),
        gap,
        const FieldLabel('Portada de la meta'),
        ArtPicker(set: ArtSet.goal, value: _skin, onChanged: (id) => setState(() => _skin = id)),
        gap,
        const FieldLabel('Icono'),
        IconChoice(value: _icon, color: 0, onChanged: (id) => setState(() => _icon = id)),
        gap,
        AppField(controller: _target, label: 'Objetivo (€)', hint: '0,00', keyboardType: decimal, error: _errors['target']),
        if (widget.editing == null) ...[
          gap,
          AppField(
            controller: _initial,
            label: 'Ya tengo ahorrado (€)',
            hint: 'Opcional',
            keyboardType: decimal,
            error: _errors['initial'],
          ),
        ],
        gap,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppField(
                controller: _monthly,
                label: 'Aportación fija (€)',
                hint: 'Opcional',
                keyboardType: decimal,
                error: _errors['monthly'],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppField(
                controller: _day,
                label: 'Día de aportación',
                hint: '1',
                keyboardType: TextInputType.number,
                error: _errors['day'],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Con una aportación fija, cada mes se apunta sola como gasto en Ahorro y se suma a la meta.',
          style: TextStyle(fontSize: 12, color: c.muted),
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.end,
          children: [
            if (widget.editing != null)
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

class _GoalMove extends ConsumerStatefulWidget {
  const _GoalMove({required this.goal, required this.deposit});

  final Goal goal;
  final bool deposit;

  @override
  ConsumerState<_GoalMove> createState() => _GoalMoveState();
}

class _GoalMoveState extends ConsumerState<_GoalMove> {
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
        : !widget.deposit && cents > widget.goal.savedCents
        ? 'No hay tanto ahorrado.'
        : null;
    setState(() => _error = error);
    if (error != null || cents == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(goalActionsProvider).move(widget.goal, cents, deposit: widget.deposit, recordMovement: _record);
      showToast(messenger, widget.deposit ? 'Aportación hecha' : 'Retirada hecha');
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
        AppField(
          controller: _amount,
          label: 'Importe (€)',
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
          title: Text(
            widget.deposit ? 'Descontarlo de mi saldo' : 'Sumarlo a mi saldo',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
          subtitle: Text(
            widget.deposit ? 'Crea un gasto en la categoría Ahorro.' : 'Crea un ingreso en la categoría Ahorro.',
            style: TextStyle(fontSize: 12, color: c.muted),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AppButton(label: 'Cancelar', kind: ButtonKind.ghost, onPressed: () => Navigator.of(context).pop()),
            const SizedBox(width: 8),
            AppButton(label: widget.deposit ? 'Aportar' : 'Retirar', onPressed: _save, loading: _saving),
          ],
        ),
      ],
    );
  }
}
