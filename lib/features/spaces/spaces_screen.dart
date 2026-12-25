import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/page.dart';
import '../../core/ui/widgets.dart';
import '../../data/repositories/spaces_repository.dart';
import '../../domain/logic/split.dart';
import '../../domain/models/space.dart';
import '../../providers/providers.dart';
import '../../providers/space_actions.dart';

// Lo que me deben (positivo) o debo (negativo) en un espacio, con lo que sigue pendiente.
int myBalanceIn(WidgetRef ref, Space space) {
  final me = ref.watch(userIdProvider);
  final expenses = ref.watch(spaceExpensesProvider(space.id)).items;
  return balances(expenses, space.memberIds)[me] ?? 0;
}

class SpacesScreen extends ConsumerWidget {
  const SpacesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final spaces = ref.watch(spacesProvider).items;
    final invites = ref.watch(spaceInvitesProvider).items;
    final balancesBySpace = {for (final s in spaces) s.id: myBalanceIn(ref, s)};
    final owed = balancesBySpace.values.where((v) => v > 0).fold(0, (a, b) => a + b);
    final owe = -balancesBySpace.values.where((v) => v < 0).fold(0, (a, b) => a + b);

    return PageScaffold(
      title: 'Espacios',
      gap: 24,
      trailing: Pressable(
        child: IconButton.filledTonal(
          tooltip: 'Nuevo espacio',
          onPressed: () => _showCreate(context),
          icon: const Icon(Icons.add),
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        ),
      ),
      children: [
        Rise(
          child: AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Balance total', style: TextStyle(color: c.muted, fontSize: 13)),
                const SizedBox(height: 4),
                CountUp(
                  value: owed - owe,
                  builder: (_, v) => Text(formatSigned(v), style: displayStyle(34, weight: FontWeight.w600)),
                ),
                const SizedBox(height: 8),
                Text('Te deben ${formatMoney(owed)} · Debes ${formatMoney(owe)}', style: TextStyle(fontSize: 13, color: c.muted)),
              ],
            ),
          ),
        ),
        if (invites.isNotEmpty)
          Rise(
            index: 1,
            child: AppCard(
              onTap: () => _showInvites(context, ref, invites),
              child: Row(
                children: [
                  Icon(Icons.mail_outline, color: c.accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      invites.length == 1 ? '1 invitación pendiente' : '${invites.length} invitaciones pendientes',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Icon(Icons.chevron_right, color: c.muted),
                ],
              ),
            ),
          ),
        if (spaces.isEmpty)
          const EmptyState(
            icon: Icons.groups_outlined,
            title: 'Aún no tienes espacios',
            text: 'Crea uno para repartir gastos con otras personas.',
          )
        else
          for (final (i, space) in spaces.indexed)
            Rise(
              index: i + 2,
              child: AppCard(
                onTap: () => context.push('/spaces/${space.id}'),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(space.name, style: displayStyle(17, weight: FontWeight.w600)),
                          Text(
                            '${space.memberIds.length} ${space.memberIds.length == 1 ? 'persona' : 'personas'}',
                            style: TextStyle(color: c.muted, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    _BalanceLabel(cents: balancesBySpace[space.id] ?? 0),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  void _showCreate(BuildContext context) => showAppSheet<void>(context, title: 'Nuevo espacio', builder: (_) => const _CreateSpaceForm());

  void _showInvites(BuildContext context, WidgetRef ref, List<Space> invites) => showAppSheet<void>(
    context,
    title: 'Invitaciones',
    builder: (_) => _InvitesList(invites: invites),
  );
}

class _BalanceLabel extends StatelessWidget {
  const _BalanceLabel({required this.cents});

  final int cents;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (cents == 0) return Text('A mano', style: TextStyle(color: c.muted, fontSize: 13));
    return Text(
      formatSigned(cents),
      style: displayStyle(16, weight: FontWeight.w600, color: cents > 0 ? c.accent : c.neg),
    );
  }
}

class _CreateSpaceForm extends ConsumerStatefulWidget {
  const _CreateSpaceForm();

  @override
  ConsumerState<_CreateSpaceForm> createState() => _CreateSpaceFormState();
}

class _CreateSpaceFormState extends ConsumerState<_CreateSpaceForm> {
  final _name = TextEditingController();
  SpaceKind _kind = SpaceKind.project;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Ponle un nombre al espacio.');
      return;
    }
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(spaceActionsProvider).create(_name.text, SpaceLook(kind: _kind));
      navigator.pop();
    } catch (e) {
      if (mounted) setState(() => _saving = false);
      showToast(messenger, errorMessage(e, fallback: 'No se pudo crear el espacio'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppField(controller: _name, label: 'Nombre', error: _error, textCapitalization: TextCapitalization.sentences, autofocus: true),
        const SizedBox(height: 14),
        Segmented<SpaceKind>(
          value: _kind,
          onChanged: (kind) => setState(() => _kind = kind),
          options: const [AppOption(SpaceKind.project, 'Viaje o evento'), AppOption(SpaceKind.ongoing, 'Día a día')],
        ),
        const SizedBox(height: 18),
        AppButton(label: 'Crear espacio', onPressed: _save, loading: _saving, block: true),
      ],
    );
  }
}

class _InvitesList extends ConsumerWidget {
  const _InvitesList({required this.invites});

  final List<Space> invites;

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

    final live = ref.watch(spaceInvitesProvider).items;
    if (live.isEmpty) return const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text('No tienes invitaciones pendientes.'));
    return Column(
      children: [
        for (final space in live)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(space.name, style: displayStyle(17, weight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(label: 'Aceptar', onPressed: () => run(() => actions.accept(space))),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppButton(label: 'Rechazar', kind: ButtonKind.secondary, onPressed: () => run(() => actions.decline(space))),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
