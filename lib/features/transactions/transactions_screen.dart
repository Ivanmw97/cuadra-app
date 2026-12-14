import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/dates.dart';
import '../../core/theme/app_colors.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/page.dart';
import '../../core/ui/widgets.dart';
import '../../domain/logic/accounts.dart';
import '../../providers/providers.dart';
import 'movement_form.dart';
import 'movement_tile.dart';

enum _TypeFilter { all, expense, income, transfer }

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _search = TextEditingController();
  String _month = currentMonth();
  _TypeFilter _type = _TypeFilter.all;
  String _category = 'all';
  String _account = 'all';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _filtersActive => _search.text.isNotEmpty || _type != _TypeFilter.all || _category != 'all' || _account != 'all';

  void _clear() => setState(() {
        _search.clear();
        _type = _TypeFilter.all;
        _category = 'all';
        _account = 'all';
      });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final movements = ref.watch(movementsProvider);
    final accounts = ref.watch(accountsProvider).items;
    final categories = ref.watch(categoriesProvider).items;
    final activeAccounts = accounts.where((a) => !a.archived).toList();

    final query = _search.text.trim().toLowerCase();
    final filtered = movements.items.where((m) {
      if (monthOf(m.date) != _month) return false;
      final typeOk = switch (_type) {
        _TypeFilter.all => true,
        _TypeFilter.transfer => m.transferId != null,
        _TypeFilter.expense => !m.isIncome,
        _TypeFilter.income => m.isIncome,
      };
      return typeOk &&
          (_category == 'all' || m.categoryId == _category) &&
          (_account == 'all' || (m.cardId == null && accountIdOf(m, accounts) == _account)) &&
          (query.isEmpty || m.description.toLowerCase().contains(query));
    }).toList();

    return PageScaffold(
      title: 'Movimientos',
      subtitle: '${filtered.length} ${filtered.length == 1 ? 'movimiento' : 'movimientos'}',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showMovementForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Añadir'),
      ),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppField(controller: _search, label: 'Buscar', hint: 'Descripción', icon: Icons.search, onChanged: (_) => setState(() {})),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AppSelect<_TypeFilter>(
                      label: 'Tipo',
                      value: _type,
                      options: const [
                        AppOption(_TypeFilter.all, 'Todos'),
                        AppOption(_TypeFilter.expense, 'Gastos'),
                        AppOption(_TypeFilter.income, 'Ingresos'),
                        AppOption(_TypeFilter.transfer, 'Traspasos'),
                      ],
                      onChanged: (value) => setState(() => _type = value),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppSelect<String>(
                      label: 'Categoría',
                      value: _category,
                      options: [const AppOption('all', 'Todas'), for (final cat in categories) AppOption(cat.id, cat.name)],
                      onChanged: (value) => setState(() => _category = value),
                    ),
                  ),
                ],
              ),
              if (activeAccounts.length > 1) ...[
                const SizedBox(height: 14),
                AppSelect<String>(
                  label: 'Cuenta',
                  value: _account,
                  options: [const AppOption('all', 'Todas'), for (final a in accounts) AppOption(a.id, a.name)],
                  onChanged: (value) => setState(() => _account = value),
                ),
              ],
              const SizedBox(height: 14),
              Align(alignment: Alignment.centerLeft, child: MonthPicker(month: _month, onChanged: (month) => setState(() => _month = month))),
              if (_filtersActive)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(onPressed: _clear, child: const Text('Quitar filtros')),
                ),
            ],
          ),
        ),
        AppCard(
          padding: EdgeInsets.zero,
          child: filtered.isEmpty
              ? EmptyState(
                  icon: Icons.swap_horiz,
                  title: movements.items.isEmpty ? 'Aún no hay movimientos' : 'Nada con estos filtros',
                  text: movements.items.isEmpty ? 'Añade tu primer gasto o ingreso para empezar.' : 'Prueba a cambiar el mes o quitar algún filtro.',
                )
              : Column(
                  children: [
                    for (var i = 0; i < filtered.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: c.line),
                      MovementTile(
                        movement: filtered[i],
                        categories: categories,
                        accounts: accounts,
                        onTap: () => showMovementForm(context, editing: filtered[i]),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
