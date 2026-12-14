import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/page.dart';
import '../../core/ui/widgets.dart';
import '../../domain/logic/accounts.dart';
import '../../providers/providers.dart';
import 'account_card.dart';
import 'account_form.dart';

class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accounts = ref.watch(accountsProvider).items;
    final movements = ref.watch(movementsProvider).items;
    final active = accounts.where((a) => !a.archived).toList();
    final archivedCount = accounts.length - active.length;
    final visible = accounts.where((a) => _showArchived || !a.archived).toList();
    final total = totalBalance(accounts, movements, upTo: today());

    return PageScaffold(
      title: 'Cuentas',
      subtitle: '${active.length} ${active.length == 1 ? 'cuenta' : 'cuentas'} · ${formatMoney(total)} en total',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAccountForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Nueva cuenta'),
      ),
      children: [
        if (active.length > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(label: 'Traspasar', kind: ButtonKind.secondary, icon: Icons.swap_horiz, onPressed: () => showTransferForm(context)),
          ),
        for (final account in visible)
          AccountCard(
            account: account,
            balance: balanceOf(account, accounts, movements, upTo: today()),
            onTap: () => showAccountForm(context, editing: account),
          ),
        if (archivedCount > 0)
          AppCard(
            child: Row(
              children: [
                Expanded(child: Text('$archivedCount ${archivedCount == 1 ? 'cuenta archivada' : 'cuentas archivadas'}', style: TextStyle(color: c.muted))),
                AppButton(
                  label: _showArchived ? 'Ocultarlas' : 'Mostrarlas',
                  kind: ButtonKind.ghost,
                  onPressed: () => setState(() => _showArchived = !_showArchived),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
