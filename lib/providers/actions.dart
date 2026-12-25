import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/repository.dart';
import '../domain/logic/accounts.dart';
import '../domain/models/account.dart';
import '../domain/models/budget.dart';
import '../domain/models/category.dart';
import '../domain/models/debt.dart';
import '../domain/models/entity.dart';
import '../domain/models/movement.dart';
import 'providers.dart';

Repositories _repositories(Ref ref) => ref.read(repositoriesProvider) ?? (throw StateError('No hay sesión iniciada'));

String _newTransferId() => '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 30)}';

class MovementActions {
  MovementActions(this._ref);

  final Ref _ref;

  Future<Movement> add(Movement draft) => _repositories(_ref).movements.add(draft);

  Future<void> update(Movement movement) => _repositories(_ref).movements.update(movement);

  // Un traspaso son dos movimientos: se borran los dos a la vez. Devuelve lo borrado para poder deshacerlo.
  Future<List<Movement>> remove(String id) async {
    final all = _ref.read(movementsProvider).items;
    final target = all.where((m) => m.id == id).firstOrNull;
    if (target == null) return const [];
    final removed = target.transferId != null ? all.where((m) => m.transferId == target.transferId).toList() : [target];
    final repo = _repositories(_ref).movements;
    for (final m in removed) {
      await repo.remove(m.id);
    }
    return removed;
  }

  // Los movimientos de espacios no se restauran: perderían el enlace con el gasto compartido.
  bool canRestore(List<Movement> removed) => !removed.any((m) => m.spaceId != null || m.spaceExpenseId != null);

  Future<void> restore(List<Movement> removed) async {
    for (final m in removed) {
      await add(m);
    }
  }
}

final movementActionsProvider = Provider<MovementActions>(MovementActions.new);

class CategoryActions {
  CategoryActions(this._ref);

  final Ref _ref;

  Future<Category> add(Category draft) => _repositories(_ref).categories.add(draft);

  Future<void> update(Category category) => _repositories(_ref).categories.update(category);

  Future<void> remove(String id) => _repositories(_ref).categories.remove(id);

  // Traspasos y similares viven en categorías propias que se crean la primera vez que hacen falta.
  Future<Category> ensure(String name, MovementType type, int color) async {
    final existing = _ref
        .read(categoriesProvider)
        .items
        .where((c) => c.type == type && c.name.toLowerCase() == name.toLowerCase())
        .firstOrNull;
    return existing ?? add(Category(id: '', name: name, type: type, color: color));
  }
}

final categoryActionsProvider = Provider<CategoryActions>(CategoryActions.new);

class BudgetActions {
  BudgetActions(this._ref);

  final Ref _ref;

  Future<Budget> add(Budget draft) => _repositories(_ref).budgets.add(draft);

  Future<void> update(Budget budget) => _repositories(_ref).budgets.update(budget);

  Future<void> remove(String id) => _repositories(_ref).budgets.remove(id);
}

final budgetActionsProvider = Provider<BudgetActions>(BudgetActions.new);

class AccountActions {
  AccountActions(this._ref);

  final Ref _ref;

  Future<Account> add(Account draft) => _repositories(_ref).accounts.add(draft);

  Future<void> update(Account account) => _repositories(_ref).accounts.update(account);

  Future<void> setMain(String id) async {
    for (final account in _ref.read(accountsProvider).items) {
      if (account.main == (account.id == id)) continue;
      await update(account.copyWith(main: account.id == id));
    }
  }

  // Los movimientos de la cuenta borrada pasan a `moveToId`; los que no tenían cuenta propia caían en la principal.
  Future<void> remove(Account target, {String? moveToId}) async {
    final repos = _repositories(_ref);
    final accounts = _ref.read(accountsProvider).items;
    final destination = accounts.where((a) => a.id == moveToId).firstOrNull;

    if (destination != null) {
      final becomesDefault = destination.main || target.main;
      if (target.main) await setMain(destination.id);

      final movements = _ref.read(movementsProvider).items.where((m) => accountIdOf(m, accounts) == target.id);
      for (final m in movements) {
        await repos.movements.update(m.copyWith(accountId: () => becomesDefault ? null : destination.id));
      }
      await _repoint(repos.recurring, target.id, becomesDefault ? null : destination.id);
      await _repointDebts(repos.debts, target.id, becomesDefault ? null : destination.id);
    }
    await repos.accounts.remove(target.id);
  }

  Future<void> _repointDebts(Repository<Debt> repo, String from, String? to) async {
    final debts = await repo.watch().first;
    for (final debt in debts.where((d) => d.accountId == from)) {
      final data = debt.toMap();
      if (to == null) {
        data.remove('accountId');
      } else {
        data['accountId'] = to;
      }
      await repo.update(Debt.fromMap(debt.id, data));
    }
  }

  // Los gastos fijos los gestiona la web: aquí solo se cambia su `accountId` y el resto del documento queda igual.
  Future<void> _repoint(Repository<RawDoc> repo, String from, String? to) async {
    final docs = await repo.watch().first;
    for (final doc in docs.where((d) => d.data['accountId'] == from)) {
      final data = Map<String, Object?>.of(doc.data);
      if (to == null) {
        data.remove('accountId');
      } else {
        data['accountId'] = to;
      }
      await repo.update(RawDoc(doc.id, data));
    }
  }

  // Dos movimientos con el mismo transferId: gasto en la cuenta de origen e ingreso en la de destino.
  Future<bool> transfer({required Account from, required Account to, required int cents, required String date}) async {
    final categories = _ref.read(categoryActionsProvider);
    final expense = await categories.ensure('Traspasos', MovementType.expense, 4);
    final income = await categories.ensure('Traspasos', MovementType.income, 4);
    final movements = _ref.read(movementActionsProvider);
    final transferId = _newTransferId();

    final out = await movements.add(
      Movement(
        id: '',
        type: MovementType.expense,
        description: 'Traspaso a ${to.name}',
        categoryId: expense.id,
        amountCents: cents,
        date: date,
        transferId: transferId,
        accountId: from.id,
      ),
    );
    try {
      await movements.add(
        Movement(
          id: '',
          type: MovementType.income,
          description: 'Traspaso desde ${from.name}',
          categoryId: income.id,
          amountCents: cents,
          date: date,
          transferId: transferId,
          accountId: to.id,
        ),
      );
      return true;
    } catch (_) {
      await _repositories(_ref).movements.remove(out.id);
      return false;
    }
  }
}

final accountActionsProvider = Provider<AccountActions>(AccountActions.new);
