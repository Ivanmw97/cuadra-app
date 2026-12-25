import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/dates.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/ui/motion.dart';
import '../../core/ui/overlays.dart';
import '../../core/ui/page.dart';
import '../../core/ui/widgets.dart';
import '../../domain/logic/accounts.dart';
import '../../providers/providers.dart';
import 'movement_form.dart';
import 'movement_tile.dart';

enum _TypeFilter { all, expense, income, transfer }

// Ámbito del lienzo: todo, solo lo personal o solo lo que viene de espacios compartidos.
enum _Scope { all, mine, spaces }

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
  _Scope _scope = _Scope.all;
  bool _searching = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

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

    final query = _search.text.trim().toLowerCase();
    final filtered = movements.items.where((m) {
      if (monthOf(m.date) != _month) return false;
      final scopeOk = switch (_scope) {
        _Scope.all => true,
        _Scope.mine => m.spaceId == null,
        _Scope.spaces => m.spaceId != null,
      };
      final typeOk = switch (_type) {
        _TypeFilter.all => true,
        _TypeFilter.transfer => m.transferId != null,
        _TypeFilter.expense => !m.isIncome,
        _TypeFilter.income => m.isIncome,
      };
      return scopeOk &&
          typeOk &&
          (_category == 'all' || m.categoryId == _category) &&
          (_account == 'all' || (m.cardId == null && accountIdOf(m, accounts) == _account)) &&
          (query.isEmpty || m.description.toLowerCase().contains(query));
    }).toList();

    final detailFilters = _type != _TypeFilter.all || _category != 'all' || _account != 'all' || _month != currentMonth();

    return TabPage(
      header: Row(
        children: [
          Expanded(
            child: Text('Movimientos', style: displayStyle(30, weight: FontWeight.w600).copyWith(letterSpacing: -0.5)),
          ),
          RoundButton(
            icon: Icons.search,
            tooltip: 'Buscar',
            active: _searching,
            onTap: () => setState(() {
              _searching = !_searching;
              if (!_searching) _search.clear();
            }),
          ),
        ],
      ),
      children: [
        // En pantallas estrechas el botón de filtros pasa a una segunda fila en vez de quedar fuera de la vista.
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final (scope, label) in const [(_Scope.all, 'Todos'), (_Scope.mine, 'Míos'), (_Scope.spaces, 'Espacios')])
              _ScopeChip(label: label, selected: _scope == scope, onTap: () => setState(() => _scope = scope)),
            RoundButton(icon: Icons.tune, tooltip: 'Filtros', active: detailFilters, onTap: () => _showFilters(context)),
          ],
        ),
        if (_searching)
          AppField(
            controller: _search,
            label: 'Buscar',
            hint: 'Descripción',
            icon: Icons.search,
            autofocus: true,
            onChanged: (_) => setState(() {}),
          ),
        Container(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(24), boxShadow: c.shadow),
          child: filtered.isEmpty
              ? EmptyState(
                  icon: Icons.swap_horiz,
                  title: movements.items.isEmpty ? 'Aún no hay movimientos' : 'Nada con estos filtros',
                  text: movements.items.isEmpty
                      ? 'Añade tu primer gasto o ingreso para empezar.'
                      : 'Prueba a cambiar el mes o quitar algún filtro.',
                )
              : MovementGroups(
                  movements: filtered,
                  categories: categories,
                  accounts: accounts,
                  onTap: (m) => showMovementForm(context, editing: m),
                  showAccount: _account == 'all',
                  showSpaceTag: _scope != _Scope.spaces,
                ),
        ),
      ],
    );
  }

  void _showFilters(BuildContext context) {
    showAppSheet<void>(
      context,
      title: 'Filtros',
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheet) {
          void change(VoidCallback fn) {
            setState(fn);
            setSheet(() {});
          }

          final accounts = ref.read(accountsProvider).items;
          final categories = ref.read(categoriesProvider).items;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSelect<_TypeFilter>(
                label: 'Tipo',
                value: _type,
                options: const [
                  AppOption(_TypeFilter.all, 'Todos'),
                  AppOption(_TypeFilter.expense, 'Gastos'),
                  AppOption(_TypeFilter.income, 'Ingresos'),
                  AppOption(_TypeFilter.transfer, 'Traspasos'),
                ],
                onChanged: (value) => change(() => _type = value),
              ),
              const SizedBox(height: 14),
              AppSelect<String>(
                label: 'Categoría',
                value: _category,
                options: [const AppOption('all', 'Todas'), for (final cat in categories) AppOption(cat.id, cat.name)],
                onChanged: (value) => change(() => _category = value),
              ),
              if (accounts.where((a) => !a.archived).length > 1) ...[
                const SizedBox(height: 14),
                AppSelect<String>(
                  label: 'Cuenta',
                  value: _account,
                  options: [const AppOption('all', 'Todas'), for (final a in accounts) AppOption(a.id, a.name)],
                  onChanged: (value) => change(() => _account = value),
                ),
              ],
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: MonthPicker(month: _month, onChanged: (month) => change(() => _month = month)),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(onPressed: () => change(_clear), child: const Text('Quitar filtros')),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ScopeChip extends StatelessWidget {
  const _ScopeChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? c.ink : c.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: selected ? null : c.shadow,
              ),
              child: Text(
                label,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: selected ? c.bg : c.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
