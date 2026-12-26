import 'package:flutter/material.dart';

import '../../core/art/art_painter.dart';
import '../../core/art/art_specs.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/icons.dart';
import '../../domain/logic/statements.dart';
import '../../domain/models/debt.dart';

String debtSkinId(Debt debt) => debt.skin ?? (debt.isCard ? artSpecs[ArtSet.card]!.first.id : artByKey(ArtSet.loan, debt.id).id);

String nextPaymentText(DebtView view) {
  final next = view.next;
  if (next == null) return 'Sin cargos próximos';
  return 'Próximo ${view.debt.isCard ? 'cargo' : 'pago'} el ${shortDate(next.chargeOn)} · ${formatMoney(next.toPay)}';
}

IconData debtIcon(Debt debt) => iconData(debt.icon ?? (debt.kind == DebtKind.other ? 'familia' : 'banco'));

// Tarjeta de crédito con el diseño elegido.
class CreditCardArt extends StatelessWidget {
  const CreditCardArt({super.key, required this.view, this.height = 196, this.onTap});

  final DebtView view;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final debt = view.debt;
    final art = ArtSurface(
      set: ArtSet.card,
      id: debtSkinId(debt),
      height: height,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  debt.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
              const Icon(Icons.credit_card, size: 22),
            ],
          ),
          // Builder: el color del texto de la portada solo está en el contexto de dentro de ArtSurface.
          Builder(
            builder: (context) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Deuda financiada', style: TextStyle(fontSize: 11, color: _faded(context))),
                Text(
                  formatMoney(debt.balanceCents),
                  style: displayStyle(30, weight: FontWeight.w600, color: DefaultTextStyle.of(context).style.color),
                ),
              ],
            ),
          ),
          Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: Builder(
                  builder: (context) => LinearProgressIndicator(
                    value: view.usagePercent / 100,
                    minHeight: 5,
                    backgroundColor: const Color(0x38FFFFFF),
                    valueColor: AlwaysStoppedAnimation(DefaultTextStyle.of(context).style.color ?? Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      'Gastado este mes ${formatMoney(view.unsettled)}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Disponible ${formatMoney(view.available)}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
    return _tappable(art, onTap, debt.name);
  }
}

// Préstamo u otra deuda con su banner.
class LoanArt extends StatelessWidget {
  const LoanArt({super.key, required this.view, this.height = 168, this.onTap});

  final DebtView view;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final debt = view.debt;
    final info = view.payoffInfo;
    final left = info != null
        ? '${info.months} ${info.months == 1 ? 'pago' : 'pagos'} hasta ${info.end}'
        : (debt.minPaymentCents > 0 ? 'Pago fijo de ${formatMoney(debt.minPaymentCents)}' : 'Sin pago fijo');
    final art = ArtSurface(
      set: ArtSet.loan,
      id: debtSkinId(debt),
      height: height,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: const Color(0x2EFFFFFF), borderRadius: BorderRadius.circular(14)),
                child: Icon(debtIcon(debt), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      debt.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      debt.lender ?? debt.kind.label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: _faded(context)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formatMoney(debt.balanceCents),
                style: displayStyle(28, weight: FontWeight.w600, color: DefaultTextStyle.of(context).style.color),
              ),
              Text(left, style: const TextStyle(fontSize: 12)),
            ],
          ),
          Text(nextPaymentText(view), style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
    return _tappable(art, onTap, debt.name);
  }
}

Color _faded(BuildContext context) => (DefaultTextStyle.of(context).style.color ?? Colors.white).withValues(alpha: 0.78);

Widget _tappable(Widget child, VoidCallback? onTap, String label) {
  if (onTap == null) return child;
  return Semantics(
    button: true,
    label: label,
    child: GestureDetector(onTap: onTap, child: child),
  );
}
