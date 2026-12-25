import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/page.dart';
import '../../core/ui/widgets.dart';
import '../../domain/logic/statements.dart';
import '../../providers/providers.dart';
import 'debt_art.dart';
import 'debt_detail_screen.dart';
import 'debt_form.dart';

class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> {
  bool _cards = true;
  bool _chosen = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final debts = [...ref.watch(debtsProvider).items]..sort((a, b) => b.balanceCents.compareTo(a.balanceCents));
    final movements = ref.watch(movementsProvider).items;
    final now = today();
    final views = [for (final d in debts) DebtView(d, movements, now)];
    final cards = views.where((v) => v.debt.isCard).toList();
    final loans = views.where((v) => !v.debt.isCard).toList();
    // Sin tarjetas pero con préstamos se muestra directamente lo que hay.
    if (!_chosen && cards.isEmpty && loans.isNotEmpty) _cards = false;
    final current = _cards ? cards : loans;

    Widget tile(bool isCards, String label, List<DebtView> list) {
      final selected = _cards == isCards;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() {
            _cards = isCards;
            _chosen = true;
          }),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(24),
              boxShadow: c.shadow,
              border: Border.all(color: selected ? c.accent : Colors.transparent, width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$label · ${list.length}',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: c.muted),
                ),
                const SizedBox(height: 3),
                Text(formatMoney(list.fold(0, (s, v) => s + v.debt.balanceCents)), style: displayStyle(20, weight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      );
    }

    return PageScaffold(
      title: 'Deudas',
      trailing: RoundButton(
        icon: Icons.add,
        tooltip: _cards ? 'Nueva tarjeta' : 'Nuevo préstamo',
        primary: true,
        onTap: () => showDebtForm(context, startAsCard: _cards),
      ),
      children: [
        if (debts.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 48),
            child: Column(
              children: [
                const EmptyState(
                  icon: Icons.credit_card_outlined,
                  title: 'Sin deudas registradas',
                  text: 'Añade una tarjeta de crédito, un préstamo o una deuda con alguien y ve cuánto debes y cuándo toca pagar.',
                ),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(label: 'Nueva tarjeta', block: true, onPressed: () => showDebtForm(context, startAsCard: true)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppButton(
                        label: 'Nuevo préstamo',
                        kind: ButtonKind.secondary,
                        block: true,
                        onPressed: () => showDebtForm(context, startAsCard: false),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pendiente en total', style: TextStyle(fontSize: 12, color: c.muted)),
                CountUp(
                  value: debts.fold(0, (s, d) => s + d.balanceCents),
                  builder: (_, v) => Text(formatMoney(v), style: displayStyle(30, weight: FontWeight.w600).copyWith(letterSpacing: -0.5)),
                ),
              ],
            ),
          ),
          Row(children: [tile(true, 'Tarjetas', cards), const SizedBox(width: 12), tile(false, 'Préstamos', loans)]),
          if (current.isEmpty)
            AppCard(
              child: Text(
                _cards
                    ? 'Aún no tienes ninguna tarjeta. Añádela para ver su límite, sus cargos y tus financiaciones.'
                    : 'Aún no tienes préstamos. Añade el del coche, la hipoteca o lo que debas a alguien.',
                style: TextStyle(color: c.muted),
              ),
            ),
          for (final view in current)
            _cards
                ? CreditCardArt(view: view, onTap: () => openDebtDetail(context, view.debt.id))
                : LoanArt(view: view, onTap: () => openDebtDetail(context, view.debt.id)),
        ],
      ],
    );
  }
}
