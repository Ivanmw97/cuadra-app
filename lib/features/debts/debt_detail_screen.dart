import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/page.dart';
import '../../core/ui/widgets.dart';
import '../../domain/logic/statements.dart';
import '../../domain/models/movement.dart';
import '../../providers/providers.dart';
import 'debt_art.dart';
import 'debt_form.dart';
import 'debt_sheets.dart';

void openDebtDetail(BuildContext context, String debtId) {
  // En el navegador raíz para que la barra flotante no tape los botones de abajo.
  Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(builder: (context) => DebtDetailScreen(debtId: debtId)));
}

class DebtDetailScreen extends ConsumerWidget {
  const DebtDetailScreen({super.key, required this.debtId});

  final String debtId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final debt = ref.watch(debtsProvider).items.where((d) => d.id == debtId).firstOrNull;
    if (debt == null) {
      return const PageScaffold(
        title: 'Deuda',
        children: [
          EmptyState(
            icon: Icons.credit_card_off_outlined,
            title: 'Esta deuda ya no existe',
            text: 'Puede que se haya borrado desde otro dispositivo.',
          ),
        ],
      );
    }
    final movements = ref.watch(movementsProvider).items;
    final view = DebtView(debt, movements, today());
    final history = movements.where((m) => m.debtId == debt.id || m.cardId == debt.id).take(3).toList();

    Widget stat(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: c.muted)),
          const SizedBox(height: 2),
          Text(value, style: displayStyle(17, weight: FontWeight.w600)),
        ],
      ),
    );

    final children = <Widget>[
      debt.isCard ? CreditCardArt(view: view, height: 178) : LoanArt(view: view, height: 178),
      if (debt.isCard) ..._cardBlocks(context, ref, view, stat) else ..._loanBlocks(context, view, stat),
      if (history.isNotEmpty)
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Últimos movimientos'),
              const SizedBox(height: 6),
              for (final m in history)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 56,
                        child: Text(shortDate(m.date), style: TextStyle(fontSize: 13, color: c.muted)),
                      ),
                      Expanded(
                        child: Text(m.description, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                      ),
                      Text(
                        formatMoney(m.amountCents),
                        style: displayStyle(13, weight: FontWeight.w600, color: m.type == MovementType.income ? c.accent : c.ink),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
    ];

    return PageScaffold(
      title: debt.name,
      trailing: IconButton.filledTonal(
        tooltip: 'Editar',
        icon: const Icon(Icons.edit_outlined, size: 18),
        onPressed: () => showDebtForm(context, editing: debt),
      ),
      bottomBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: Row(
            children: [
              if (debt.isCard && view.upcoming.isNotEmpty && view.upcoming.first.spent > 0) ...[
                Expanded(
                  child: AppButton(
                    label: 'Financiar parte',
                    kind: ButtonKind.secondary,
                    block: true,
                    onPressed: () => showFinanceSheet(context, debt, view.upcoming.first),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              if (debt.balanceCents > 0)
                Expanded(
                  child: AppButton(label: 'Registrar pago', block: true, onPressed: () => showPaymentSheet(context, debt)),
                ),
            ],
          ),
        ),
      ),
      children: children,
    );
  }

  List<Widget> _cardBlocks(BuildContext context, WidgetRef ref, DebtView view, Widget Function(String, String) stat) {
    final c = context.colors;
    final debt = view.debt;
    final first = view.upcoming.isEmpty ? null : view.upcoming.first;
    return [
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Límite usado', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                ),
                Text('${formatMoney(view.used)} de ${formatMoney(debt.limitCents)}', style: TextStyle(fontSize: 13, color: c.muted)),
              ],
            ),
            const SizedBox(height: 10),
            AppProgressBar(
              percent: view.usagePercent,
              tone: view.usagePercent > 90
                  ? Tone.bad
                  : view.usagePercent > 75
                  ? Tone.warn
                  : Tone.good,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (view.fixedMonthly > 0) ToneChip('Pago fijo ${formatMoney(view.fixedMonthly)} al mes'),
                if (debt.dueDay > 0) ToneChip('Se cobra el día ${debt.dueDay}'),
              ],
            ),
          ],
        ),
      ),
      if (first != null)
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle('Gastos de ${monthName(first.month)}'),
              const SizedBox(height: 12),
              Row(
                children: [
                  stat('Gastado', formatMoney(first.spent)),
                  stat('Pago fijo', formatMoney(first.fixed)),
                  stat('Se financia', formatMoney(first.financed)),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(14)),
                child: Text(
                  'Se cobra el ${shortDate(first.chargeOn)}: ${formatMoney(first.toPay)}. Tu deuda financiada pasará a ${formatMoney(first.balanceAfter)}.',
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
              ),
            ],
          ),
        ),
      if (view.activePlans.isNotEmpty)
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Financiaciones'),
              for (final plan in view.activePlans)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(plan.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                          ),
                          Text(
                            '${formatMoney(plan.totalCents ~/ plan.months)} / mes',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      AppProgressBar(percent: planPaidCount(plan, view.closedMonth) / plan.months * 100),
                      const SizedBox(height: 6),
                      Text(
                        '${planPaidCount(plan, view.closedMonth)} de ${plan.months} pagos · total ${formatMoney(plan.totalCents)}',
                        style: TextStyle(fontSize: 12, color: c.muted),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
    ];
  }

  List<Widget> _loanBlocks(BuildContext context, DebtView view, Widget Function(String, String) stat) {
    final c = context.colors;
    final debt = view.debt;
    final info = view.payoffInfo;
    return [
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                stat('Pago fijo', formatMoney(debt.minPaymentCents)),
                stat('TAE', debt.aprPercent > 0 ? '${debt.aprPercent.toString().replaceAll('.', ',')} %' : '—'),
                stat('Día de cobro', debt.dueDay > 0 ? '${debt.dueDay}' : '—'),
              ],
            ),
            if (info != null) ...[
              const SizedBox(height: 14),
              Text('A este ritmo', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(height: 4),
              Text(
                'Terminarás en ${info.end} y habrás pagado unos ${formatMoney(info.interestCents)} de intereses.',
                style: TextStyle(fontSize: 13, color: c.muted, height: 1.45),
              ),
            ],
          ],
        ),
      ),
    ];
  }
}
