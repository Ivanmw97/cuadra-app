import 'dart:async';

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
import '../../providers/search_state.dart';
import 'movement_form.dart';
import 'movement_search.dart';
import 'movement_tile.dart';
import 'scope_filter.dart';

enum _TypeFilter { all, expense, income, transfer }

// Ámbito: todo, solo lo personal o solo lo que viene de espacios compartidos.
enum _Scope { all, mine, spaces }

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  Timer? _debounce;
  // Texto ya aplicado a la lista: sigue al campo con una espera de 250 ms.
  String _query = '';
  String _month = currentMonth();
  _TypeFilter _type = _TypeFilter.all;
  String _category = 'all';
  String _account = 'all';
  _Scope _scope = _Scope.all;

  @override
  void initState() {
    super.initState();
    // El estado de búsqueda vive en el contenedor y sobrevive a un cierre de sesión: se parte siempre de «sin buscar».
    Future.microtask(() {
      if (mounted) ref.read(movementSearchActiveProvider.notifier).set(false);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _openSearch() {
    ref.read(movementSearchActiveProvider.notifier).set(true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  void _closeSearch() {
    _debounce?.cancel();
    _searchController.clear();
    _searchFocus.unfocus();
    setState(() => _query = '');
    ref.read(movementSearchActiveProvider.notifier).set(false);
  }

  void _onSearchChanged(String text) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _query = text.trim());
    });
  }

  void _clearQuery() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() => _query = '');
    _searchFocus.requestFocus();
  }

  void _clear() => setState(() {
    _type = _TypeFilter.all;
    _category = 'all';
    _account = 'all';
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final searching = ref.watch(movementSearchActiveProvider);
    final movements = ref.watch(movementsProvider);
    final accounts = ref.watch(accountsProvider).items;
    final categories = ref.watch(categoriesProvider).items;
    final duration = motionOff(context) ? Duration.zero : const Duration(milliseconds: 200);

    String? accountNameOf(m) => accounts.where((a) => a.id == accountIdOf(m, accounts)).firstOrNull?.name;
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
          matchesSearch(m, _query, categories: categories, accounts: accounts, accountName: accountNameOf(m));
    }).toList();

    final detailFilters = _type != _TypeFilter.all || _category != 'all' || _account != 'all' || _month != currentMonth();

    final header = AnimatedSwitcher(
      duration: duration,
      child: searching
          ? _SearchField(
              key: const Key('search-field'),
              controller: _searchController,
              focusNode: _searchFocus,
              onChanged: _onSearchChanged,
              onClear: _clearQuery,
              onCancel: _closeSearch,
            )
          : Row(
              key: const Key('title-row'),
              children: [
                Expanded(
                  child: Text('Movimientos', style: displayStyle(30, weight: FontWeight.w600).copyWith(letterSpacing: -0.5)),
                ),
                RoundButton(icon: Icons.search, tooltip: 'Buscar', onTap: _openSearch),
              ],
            ),
    );

    return PopScope(
      canPop: !searching,
      onPopInvokedWithResult: (didPop, _) => didPop ? null : _closeSearch(),
      child: TabPage(
        header: header,
        children: [
          Row(
            children: [
              Expanded(
                child: ScopeSegmented<_Scope>(
                  value: _scope,
                  options: const [(_Scope.all, 'Todos'), (_Scope.mine, 'Míos'), (_Scope.spaces, 'Espacios')],
                  onChanged: (scope) => setState(() => _scope = scope),
                ),
              ),
              const SizedBox(width: 8),
              FilterButton(active: detailFilters, onTap: () => _showFilters(context)),
            ],
          ),
          if (_query.isNotEmpty)
            Text('${filtered.length} ${filtered.length == 1 ? 'resultado' : 'resultados'}', style: TextStyle(fontSize: 13, color: c.muted)),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
            decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(24), boxShadow: c.shadow),
            child: filtered.isEmpty
                ? _query.isNotEmpty
                      ? EmptyState(
                          icon: Icons.search_off,
                          title: 'Sin resultados',
                          text: 'Nada coincide con «$_query».',
                          action: AppButton(label: 'Borrar búsqueda', kind: ButtonKind.secondary, onPressed: _clearQuery),
                        )
                      : EmptyState(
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
                    highlight: _query,
                  ),
          ),
        ],
      ),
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

// La cabecera se convierte en el sitio en un campo de búsqueda: píldora con lupa y borrar, y «Cancelar» a la derecha.
class _SearchField extends StatelessWidget {
  const _SearchField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onClear,
    required this.onCancel,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 44,
            decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(22), boxShadow: c.shadow),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 14, right: 8),
                  child: Icon(Icons.search, size: 20, color: c.muted),
                ),
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    onChanged: onChanged,
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(fontSize: 15),
                    decoration: InputDecoration(
                      hintText: 'Buscar',
                      hintStyle: TextStyle(color: c.muted, fontSize: 15),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                if (controller.text.isNotEmpty)
                  IconButton(
                    tooltip: 'Borrar',
                    icon: Icon(Icons.close, size: 18, color: c.muted),
                    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                    onPressed: onClear,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 4),
        TextButton(
          onPressed: onCancel,
          style: TextButton.styleFrom(minimumSize: const Size(44, 44), padding: const EdgeInsets.symmetric(horizontal: 10)),
          child: Text(
            'Cancelar',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c.accent),
          ),
        ),
      ],
    );
  }
}
