import 'package:flutter/material.dart';

import '../../core/banks.dart';
import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/contrast.dart';
import '../../core/ui/icons.dart';
import '../../domain/models/account.dart';

// Lo que ya hay de la cuenta: movimiento del mes y último apunte. No se guarda nada nuevo.
class AccountActivity {
  const AccountActivity({this.income = 0, this.expense = 0, this.lastDescription, this.lastDate});

  final int income;
  final int expense;
  final String? lastDescription;
  final String? lastDate;

  String get monthLine => '${formatSigned(income)} · −${formatMoney(expense)} este mes';

  // "Último: Café · hoy"; las fechas lejanas salen cortas ("21 dic").
  String? get lastLine {
    final description = lastDescription;
    final date = lastDate;
    if (description == null || date == null) return null;
    final label = dayLabel(date);
    final when = label == 'Hoy' || label == 'Ayer' ? label.toLowerCase() : shortDate(date);
    return 'Último: $description · $when';
  }
}

// Fondo de la tarjeta y colores de texto e iconos calculados sobre él, con 4,5:1 como mínimo.
({LinearGradient gradient, Readable tone}) accountLook(AppColors c, Account account) {
  final base = bankGradient(c, account.bank, account.color);
  final tone = readableOn(base.colors);
  return (gradient: LinearGradient(begin: base.begin, end: base.end, colors: tone.backgrounds), tone: tone);
}

class AccountCard extends StatelessWidget {
  const AccountCard({
    super.key,
    required this.account,
    required this.balance,
    required this.onTap,
    this.strip = false,
    this.activity = const AccountActivity(),
  });

  final Account account;
  final int balance;
  final VoidCallback onTap;
  // Cabecera de una tarjeta que queda parcialmente tapada por la siguiente en la pila.
  final bool strip;
  final AccountActivity activity;

  static const stripHeight = 92.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final look = accountLook(c, account);
    final tone = look.tone;
    if (strip) return _strip(look);
    return Opacity(
      opacity: account.archived ? 0.6 : 1,
      child: Material(
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(gradient: look.gradient),
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 168),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(color: tone.text.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(12)),
                          child: Icon(iconData(account.icon ?? account.defaultIcon), color: tone.text, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                account.name,
                                overflow: TextOverflow.ellipsis,
                                style: displayStyle(16, weight: FontWeight.w600, color: tone.text),
                              ),
                              Text(
                                '${account.bank != null ? '${account.bank} · ' : ''}${account.kind.label}',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: tone.secondary),
                              ),
                            ],
                          ),
                        ),
                        if (account.main) _Badge('Principal', tone: tone) else if (account.archived) _Badge('Archivada', tone: tone),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text('Saldo', style: TextStyle(fontSize: 12, color: tone.secondary)),
                    const SizedBox(height: 2),
                    Text(
                      formatMoney(balance),
                      style: displayStyle(28, color: tone.text).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                    const SizedBox(height: 10),
                    _ActivityLines(activity: activity, tone: tone),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _strip(({LinearGradient gradient, Readable tone}) look) {
    final tone = look.tone;
    return Opacity(
      opacity: account.archived ? 0.6 : 1,
      child: Material(
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        elevation: 0,
        child: Ink(
          decoration: BoxDecoration(
            gradient: look.gradient,
            boxShadow: const [BoxShadow(color: Color(0x24000000), blurRadius: 24, offset: Offset(0, -6))],
          ),
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: stripHeight,
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(iconData(account.icon ?? account.defaultIcon), color: tone.text, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              account.name,
                              overflow: TextOverflow.ellipsis,
                              style: displayStyle(16, weight: FontWeight.w600, color: tone.text),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formatMoney(balance),
                            style: displayStyle(16, weight: FontWeight.w600, color: tone.text),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      _ActivityLines(activity: activity, tone: tone),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivityLines extends StatelessWidget {
  const _ActivityLines({required this.activity, required this.tone});

  final AccountActivity activity;
  final Readable tone;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: 12, color: tone.secondary, height: 1.3, fontFeatures: const [FontFeature.tabularFigures()]);
    final last = activity.lastLine;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(activity.monthLine, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
        if (last != null) Text(last, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label, {required this.tone});

  final String label;
  final Readable tone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: tone.text.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(99)),
    child: Text(
      label,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: tone.text),
    ),
  );
}
