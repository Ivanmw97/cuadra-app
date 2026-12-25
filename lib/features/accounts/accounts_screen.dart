import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/page.dart';
import '../../core/ui/widgets.dart';
import '../../domain/logic/accounts.dart';
import '../../domain/logic/summary.dart';
import '../../domain/models/account.dart';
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

    // Con lo que ya hay: lo del mes sale de los totales de Resumen y el último apunte es el más reciente de la cuenta.
    AccountActivity activityOf(Account account) {
      final own = filterByAccount(movements, accounts, account.id);
      final month = totals(inMonth(own, currentMonth()));
      final last = own.firstOrNull;
      return AccountActivity(income: month.income, expense: month.expense, lastDescription: last?.description, lastDate: last?.date);
    }

    return PageScaffold(
      title: 'Cuentas',
      trailing: RoundButton(icon: Icons.add, tooltip: 'Nueva cuenta', primary: true, onTap: () => showAccountForm(context)),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total en cuentas', style: TextStyle(fontSize: 12, color: c.muted)),
              CountUp(
                value: total,
                builder: (_, v) => Text(formatMoney(v), style: displayStyle(34, weight: FontWeight.w600).copyWith(letterSpacing: -1)),
              ),
            ],
          ),
        ),
        if (active.length > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: 'Traspasar',
              kind: ButtonKind.secondary,
              icon: Icons.swap_horiz,
              onPressed: () => showTransferForm(context),
            ),
          ),
        // Tarjetas apiladas: cada una asoma por su cabecera bajo la siguiente.
        Column(
          children: [
            for (final (i, account) in visible.indexed)
              if (i < visible.length - 1)
                SizedBox(
                  height: AccountCard.stripHeight,
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    minHeight: 0,
                    maxHeight: AccountCard.stripHeight + 28,
                    child: SizedBox(
                      height: AccountCard.stripHeight + 28,
                      child: AccountCard(
                        strip: true,
                        account: account,
                        balance: balanceOf(account, accounts, movements, upTo: today()),
                        activity: activityOf(account),
                        onTap: () => showAccountForm(context, editing: account),
                      ),
                    ),
                  ),
                )
              else
                AccountCard(
                  account: account,
                  balance: balanceOf(account, accounts, movements, upTo: today()),
                  activity: activityOf(account),
                  onTap: () => showAccountForm(context, editing: account),
                ),
          ],
        ),
        if (archivedCount > 0)
          AppCard(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '$archivedCount ${archivedCount == 1 ? 'cuenta archivada' : 'cuentas archivadas'}',
                    style: TextStyle(color: c.muted),
                  ),
                ),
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
