import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/page.dart';
import '../../core/ui/widgets.dart';
import '../../domain/logic/split.dart';
import '../../domain/models/space.dart';
import '../../providers/providers.dart';
import '../../providers/space_actions.dart';

class SpaceDetailScreen extends ConsumerWidget {
  const SpaceDetailScreen({super.key, required this.spaceId});

  final String spaceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final space = ref.watch(spacesProvider).items.where((s) => s.id == spaceId).firstOrNull;
    if (space == null) {
      return const PageScaffold(
        title: 'Espacio',
        children: [
          EmptyState(icon: Icons.groups_outlined, title: 'Este espacio ya no está', text: 'Puede que lo hayan borrado o hayas salido.'),
        ],
      );
    }

    final me = ref.watch(userIdProvider);
    final expenses = ref.watch(spaceExpensesProvider(spaceId)).items;
    final balance = balances(expenses, space.memberIds);
    final mine = balance[me] ?? 0;
    final transfers = settlements(balance).where((t) => t.from == me || t.to == me).toList();
    final total = expenses.where((e) => e.payment == null).fold(0, (sum, e) => sum + e.amountCents);
    final incoming = expenses.where((e) => e.payment?.state == PaymentState.proposed && e.payment?.to == me).toList();

    return PageScaffold(
      title: space.name,
      trailing: IconButton(
        tooltip: 'Miembros y ajustes',
        onPressed: () => _showMembers(context, space),
        icon: const Icon(Icons.more_horiz),
      ),
      children: [
        Rise(
          child: AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tu balance', style: TextStyle(color: c.muted, fontSize: 13)),
                const SizedBox(height: 4),
                CountUp(
                  value: mine,
                  builder: (_, v) => Text(formatSigned(v), style: displayStyle(34, weight: FontWeight.w600)),
                ),
                if (transfers.isNotEmpty) const SizedBox(height: 12),
                for (final t in transfers)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      t.to == me
                          ? '${space.nameOf(t.from)} te debe ${formatMoney(t.cents)}'
                          : 'Debes ${formatMoney(t.cents)} a ${space.nameOf(t.to)}',
                      style: TextStyle(fontSize: 13, color: c.muted),
                    ),
                  ),
              ],
            ),
          ),
        ),
        for (final payment in incoming)
          Rise(
            index: 1,
            child: _IncomingPayment(space: space, expense: payment),
          ),
        Rise(
          index: 2,
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Gastos', style: displayStyle(17, weight: FontWeight.w600)),
                    ),
                    Text('Total ${formatMoney(total)}', style: TextStyle(color: c.muted, fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 8),
                if (expenses.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text('Aún no hay gastos.', style: TextStyle(color: c.muted)),
                  ),
                for (final e in expenses) _ExpenseRow(space: space, expense: e),
              ],
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Añadir gasto',
                icon: Icons.add,
                onPressed: () => showAppSheet<void>(
                  context,
                  title: 'Añadir gasto',
                  builder: (_) => _ExpenseForm(space: space),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton(
                label: 'Registrar pago',
                kind: ButtonKind.secondary,
                onPressed: () => showAppSheet<void>(
                  context,
                  title: 'Registrar un pago',
                  builder: (_) => _PaymentForm(space: space),
                ),
              ),
            ),
          ],
        ),
        if (expenses.any((e) => e.status == ExpenseStatus.pending))
          AppButton(
            label: 'Marcar todo como pagado',
            kind: ButtonKind.ghost,
            onPressed: () => showAppSheet<void>(
              context,
              title: 'Marcar como pagado',
              builder: (_) => _SettleForm(space: space, expenses: expenses),
            ),
          ),
      ],
    );
  }

  void _showMembers(BuildContext context, Space space) => showAppSheet<void>(
    context,
    title: 'Miembros',
    builder: (_) => _MembersSheet(spaceId: space.id),
  );
}

class _ExpenseRow extends ConsumerWidget {
  const _ExpenseRow({required this.space, required this.expense});

  final Space space;
  final SharedExpense expense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final me = ref.watch(userIdProvider);
    final payment = expense.payment;
    final who = expense.paidBy == me ? 'Pagaste tú' : 'Pagó ${space.nameOf(expense.paidBy)}';
    final subtitle = payment == null
        ? '$who · ${shortDate(expense.date)}'
        : switch (payment.state) {
            PaymentState.proposed => 'Pago a ${space.nameOf(payment.to)}: pendiente de aceptar',
            PaymentState.rejected => 'Pago rechazado',
            PaymentState.accepted => 'Pago de ${space.nameOf(expense.paidBy)} a ${space.nameOf(payment.to)}',
          };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.description,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(subtitle, style: TextStyle(color: c.muted, fontSize: 12.5)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (expense.status != ExpenseStatus.pending && payment == null) ...[
            const ToneChip('Pagado', tone: Tone.good),
            const SizedBox(width: 8),
          ],
          Text(formatMoney(expense.amountCents), style: displayStyle(15, weight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _IncomingPayment extends ConsumerWidget {
  const _IncomingPayment({required this.space, required this.expense});

  final Space space;
  final SharedExpense expense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(spaceActionsProvider);
    final messenger = ScaffoldMessenger.of(context);
    Future<void> run(Future<void> Function() action) async {
      try {
        await action();
      } catch (e) {
        showToast(messenger, errorMessage(e));
      }
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${space.nameOf(expense.paidBy)} dice que te ha pagado ${formatMoney(expense.amountCents)}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppButton(label: 'Aceptar', onPressed: () => run(() => actions.acceptPayment(space, expense))),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: 'Rechazar',
                  kind: ButtonKind.secondary,
                  onPressed: () => run(() => actions.rejectPayment(space, expense)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExpenseForm extends ConsumerStatefulWidget {
  const _ExpenseForm({required this.space});

  final Space space;

  @override
  ConsumerState<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends ConsumerState<_ExpenseForm> {
  final _description = TextEditingController();
  final _amount = TextEditingController();
  final _errors = <String, String>{};
  bool _saving = false;

  @override
  void dispose() {
    _description.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final cents = parseMoney(_amount.text);
    _errors
      ..clear()
      ..addAll({
        if (_description.text.trim().isEmpty) 'description': 'Escribe qué has pagado.',
        if (cents == null || cents <= 0) 'amount': 'Escribe un importe mayor que 0.',
      });
    if (_errors.isNotEmpty) {
      setState(() {});
      return;
    }
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(spaceActionsProvider).addExpense(widget.space, description: _description.text.trim(), cents: cents!, date: today());
      navigator.pop();
    } catch (e) {
      if (mounted) setState(() => _saving = false);
      showToast(messenger, errorMessage(e, fallback: 'No se pudo guardar el gasto'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppField(
          controller: _description,
          label: 'Descripción',
          error: _errors['description'],
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 12),
        AppField(
          controller: _amount,
          label: 'Importe',
          error: _errors['amount'],
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          suffix: const Text('€'),
        ),
        const SizedBox(height: 6),
        Text(
          'Se reparte a partes iguales entre ${widget.space.memberIds.length} personas.',
          style: TextStyle(color: context.colors.muted, fontSize: 12.5),
        ),
        const SizedBox(height: 16),
        AppButton(label: 'Guardar gasto', onPressed: _save, loading: _saving, block: true),
      ],
    );
  }
}

class _PaymentForm extends ConsumerStatefulWidget {
  const _PaymentForm({required this.space});

  final Space space;

  @override
  ConsumerState<_PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends ConsumerState<_PaymentForm> {
  final _amount = TextEditingController();
  bool _paid = true;
  String? _person;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save(String? person) async {
    final cents = parseMoney(_amount.text);
    if (person == null || cents == null || cents <= 0) {
      setState(() => _error = 'Escribe un importe mayor que 0.');
      return;
    }
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(spaceActionsProvider);
    setState(() => _saving = true);
    try {
      if (_paid) {
        await actions.addOutgoingPayment(widget.space, person, cents, today());
      } else {
        await actions.addIncomingPayment(widget.space, person, cents, today());
      }
      navigator.pop();
    } catch (e) {
      if (mounted) setState(() => _saving = false);
      showToast(messenger, errorMessage(e, fallback: 'No se pudo registrar el pago'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(userIdProvider);
    final others = widget.space.memberIds.where((id) => id != me).toList();
    final person = _person ?? others.firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Segmented<bool>(
          value: _paid,
          onChanged: (v) => setState(() => _paid = v),
          options: const [AppOption(true, 'He pagado a alguien'), AppOption(false, 'Me han pagado')],
        ),
        const SizedBox(height: 14),
        AppSelect<String>(
          label: 'Persona',
          value: person,
          options: [for (final id in others) AppOption(id, widget.space.nameOf(id))],
          onChanged: (v) => setState(() => _person = v),
        ),
        const SizedBox(height: 12),
        AppField(
          controller: _amount,
          label: 'Importe',
          error: _error,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          suffix: const Text('€'),
        ),
        const SizedBox(height: 16),
        AppButton(label: 'Registrar pago', onPressed: others.isEmpty ? null : () => _save(person), loading: _saving, block: true),
      ],
    );
  }
}

class _SettleForm extends ConsumerStatefulWidget {
  const _SettleForm({required this.space, required this.expenses});

  final Space space;
  final List<SharedExpense> expenses;

  @override
  ConsumerState<_SettleForm> createState() => _SettleFormState();
}

class _SettleFormState extends ConsumerState<_SettleForm> {
  bool _reflect = true;
  bool _saving = false;

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(spaceActionsProvider).markPaid(widget.space, widget.expenses, reflect: _reflect);
      navigator.pop();
    } catch (e) {
      if (mounted) setState(() => _saving = false);
      showToast(messenger, errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _reflect,
          onChanged: (v) => setState(() => _reflect = v ?? true),
          title: const Text('Reflejar mi parte en mi cuenta'),
          controlAffinity: ListTileControlAffinity.leading,
        ),
        const SizedBox(height: 12),
        AppButton(label: 'Marcar como pagado', onPressed: _save, loading: _saving, block: true),
      ],
    );
  }
}

class _MembersSheet extends ConsumerStatefulWidget {
  const _MembersSheet({required this.spaceId});

  final String spaceId;

  @override
  ConsumerState<_MembersSheet> createState() => _MembersSheetState();
}

class _MembersSheetState extends ConsumerState<_MembersSheet> {
  final _email = TextEditingController();
  String? _error;
  bool _confirming = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _invite(Space space) async {
    final email = _email.text.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _error = 'Escribe un correo válido.');
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(spaceActionsProvider).invite(space.id, email);
      _email.clear();
      setState(() => _error = null);
    } catch (e) {
      showToast(messenger, errorMessage(e, fallback: 'No se pudo enviar la invitación'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final space = ref.watch(spacesProvider).items.where((s) => s.id == widget.spaceId).firstOrNull;
    if (space == null) return const SizedBox.shrink();
    final me = ref.watch(userIdProvider);
    final isOwner = space.ownerId == me;
    final actions = ref.read(spaceActionsProvider);
    final router = GoRouter.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    Future<void> leaveOrRemove() async {
      if (!_confirming) {
        setState(() => _confirming = true);
        return;
      }
      try {
        if (isOwner) {
          await actions.remove(space.id);
        } else {
          await actions.leave(space);
        }
        navigator.pop();
        router.go('/spaces');
      } catch (e) {
        showToast(messenger, errorMessage(e));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final id in space.memberIds)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(space.nameOf(id) + (id == me ? ' (tú)' : '')),
            subtitle: Text(space.members[id]?.email ?? ''),
          ),
        for (final email in space.invitedEmails)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(email),
            subtitle: const Text('Invitación pendiente'),
            trailing: IconButton(
              tooltip: 'Cancelar invitación',
              icon: const Icon(Icons.close),
              onPressed: () => actions.cancelInvite(space.id, email),
            ),
          ),
        const SizedBox(height: 8),
        AppField(
          controller: _email,
          label: 'Invitar por correo',
          error: _error,
          keyboardType: TextInputType.emailAddress,
          onSubmitted: (_) => _invite(space),
        ),
        const SizedBox(height: 10),
        AppButton(label: 'Enviar invitación', kind: ButtonKind.secondary, onPressed: () => _invite(space)),
        const SizedBox(height: 18),
        if (_confirming)
          Text(
            isOwner
                ? 'Se borrarán el espacio y todos sus gastos para todos. Esto no se puede deshacer.'
                : 'Saldrás del espacio y dejarás de ver sus gastos.',
            style: TextStyle(color: c.muted, fontSize: 13),
          ),
        const SizedBox(height: 8),
        AppButton(
          label: _confirming ? 'Confirmar' : (isOwner ? 'Borrar espacio' : 'Salir del espacio'),
          kind: ButtonKind.danger,
          onPressed: leaveOrRemove,
        ),
      ],
    );
  }
}
