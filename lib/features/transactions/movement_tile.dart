import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/dates.dart';
import '../../core/format/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/icons.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/widgets.dart';
import '../../domain/logic/accounts.dart';
import '../../domain/models/account.dart';
import '../../domain/models/category.dart';
import '../../domain/models/movement.dart';
import '../../providers/highlight.dart';
import 'movement_search.dart';

class MovementTile extends ConsumerStatefulWidget {
  const MovementTile({
    super.key,
    required this.movement,
    required this.categories,
    required this.accounts,
    required this.onTap,
    this.showAccount = true,
    this.showSpaceTag = true,
    this.showDay = false,
    this.highlight = '',
  });

  final Movement movement;
  final List<Category> categories;
  final List<Account> accounts;
  final VoidCallback onTap;
  // Se ocultan cuando la lista ya los da por supuestos (una sola cuenta elegida, filtro de espacios).
  final bool showAccount;
  final bool showSpaceTag;
  // Sin cabecera de día, el día va al principio de la línea de detalle.
  final bool showDay;
  // Texto buscado: se resalta donde coincide con el detalle.
  final String highlight;

  @override
  ConsumerState<MovementTile> createState() => _MovementTileState();
}

class _MovementTileState extends ConsumerState<MovementTile> {
  Movement get movement => widget.movement;

  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context, duration: const Duration(milliseconds: 300), alignment: 0.3, curve: Curves.easeOut);
    });
  }

  @override
  void initState() {
    super.initState();
    if (ref.read(highlightedMovementProvider) == movement.id) _reveal();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(highlightedMovementProvider, (_, id) {
      if (id == movement.id) _reveal();
    });
    final highlighted = ref.watch(highlightedMovementProvider) == movement.id;
    final categories = widget.categories;
    final accounts = widget.accounts;
    final onTap = widget.onTap;
    final c = context.colors;
    final category = categories.where((cat) => cat.id == movement.categoryId).firstOrNull;
    final multipleAccounts = widget.showAccount && accounts.where((a) => !a.archived).length > 1;
    final accountName = accounts.where((a) => a.id == accountIdOf(movement, accounts)).firstOrNull?.name;

    final details = [
      if (widget.showDay) dayLabel(movement.date),
      category?.name ?? 'Sin categoría',
      if (movement.cardId != null) 'Tarjeta' else if (multipleAccounts && accountName != null) accountName,
    ].join(' · ');

    return Pressable(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: highlighted ? c.accentSoft : c.accentSoft.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(14)),
                child: Icon(iconData(iconIdFor(category)), size: 20, color: c.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: _Description(text: movement.description, highlight: widget.highlight),
                        ),
                        if (movement.transferId != null) ...[const SizedBox(width: 8), const ToneChip('Traspaso')],
                        if (movement.spaceId != null) ...[const SizedBox(width: 8), const ToneChip('Espacio')],
                      ],
                    ),
                    Text(
                      details,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: c.muted, height: 1.3),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${movement.isIncome ? '+' : '−'}${formatMoney(movement.amountCents)}',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: movement.isIncome ? c.accent : c.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Movimientos agrupados por día, con el total del día a la derecha del encabezado. Espera la lista ya ordenada por fecha.
class MovementGroups extends StatelessWidget {
  const MovementGroups({
    super.key,
    required this.movements,
    required this.categories,
    required this.accounts,
    required this.onTap,
    this.showAccount = true,
    this.showSpaceTag = true,
    this.inlineDay = false,
    this.highlight = '',
  });

  final List<Movement> movements;
  final List<Category> categories;
  final List<Account> accounts;
  final ValueChanged<Movement> onTap;
  final bool showAccount;
  final bool showSpaceTag;
  // Lista corta sin cabeceras de día (Resumen): cada fila lleva su día en la línea de detalle.
  final bool inlineDay;
  final String highlight;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (inlineDay) {
      return Column(
        children: [
          for (final m in movements)
            MovementTile(
              movement: m,
              categories: categories,
              accounts: accounts,
              onTap: () => onTap(m),
              showAccount: showAccount,
              showSpaceTag: showSpaceTag,
              showDay: true,
              highlight: highlight,
            ),
        ],
      );
    }
    final groups = <String, List<Movement>>{};
    for (final m in movements) {
      groups.putIfAbsent(m.date, () => []).add(m);
    }
    return Column(
      children: [
        for (final entry in groups.entries) ...[
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 28),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      dayLabel(entry.key),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: c.muted),
                    ),
                  ),
                  Text(
                    formatSigned(entry.value.fold(0, (sum, m) => sum + (m.isIncome ? m.amountCents : -m.amountCents))),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: c.muted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final m in entry.value)
            MovementTile(
              movement: m,
              categories: categories,
              accounts: accounts,
              onTap: () => onTap(m),
              showAccount: showAccount,
              showSpaceTag: showSpaceTag,
              highlight: highlight,
            ),
        ],
      ],
    );
  }
}

// Detalle de la fila; con una búsqueda, la parte que coincide va resaltada.
class _Description extends StatelessWidget {
  const _Description({required this.text, required this.highlight});

  final String text;
  final String highlight;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontWeight: FontWeight.w500, fontSize: 14, height: 1.3);
    final match = matchInDescription(text, highlight);
    if (match == null) return Text(text, overflow: TextOverflow.ellipsis, style: style);
    final c = context.colors;
    return Text.rich(
      TextSpan(
        style: style.copyWith(color: c.ink),
        children: [
          TextSpan(text: text.substring(0, match.start)),
          TextSpan(
            text: text.substring(match.start, match.end),
            style: TextStyle(backgroundColor: c.accentSoft, color: c.accent, fontWeight: FontWeight.w700),
          ),
          TextSpan(text: text.substring(match.end)),
        ],
      ),
      overflow: TextOverflow.ellipsis,
    );
  }
}
