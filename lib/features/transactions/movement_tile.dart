import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/icons.dart';
import '../../core/ui/widgets.dart';
import '../../domain/logic/accounts.dart';
import '../../domain/models/account.dart';
import '../../domain/models/category.dart';
import '../../domain/models/movement.dart';

class MovementTile extends StatelessWidget {
  const MovementTile({super.key, required this.movement, required this.categories, required this.accounts, required this.onTap});

  final Movement movement;
  final List<Category> categories;
  final List<Account> accounts;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final category = categories.where((cat) => cat.id == movement.categoryId).firstOrNull;
    final multipleAccounts = accounts.where((a) => !a.archived).length > 1;
    final accountName = accounts.where((a) => a.id == accountIdOf(movement, accounts)).firstOrNull?.name;

    final details = [
      category?.name ?? 'Sin categoría',
      shortDate(movement.date),
      if (movement.cardId != null) 'con tarjeta' else if (multipleAccounts && accountName != null) accountName,
    ].join(' · ');

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            IconBadge(icon: iconIdFor(category), color: category?.color ?? 4),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text(movement.description, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5))),
                      if (movement.transferId != null) ...[const SizedBox(width: 8), const ToneChip('Traspaso')],
                      if (movement.spaceId != null) ...[const SizedBox(width: 8), const ToneChip('Espacio')],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(details, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: c.muted)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${movement.isIncome ? '+' : '−'}${formatMoney(movement.amountCents)}',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: movement.isIncome ? c.accent : c.ink, fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
      ),
    );
  }
}
