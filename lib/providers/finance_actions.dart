import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format/dates.dart';
import '../data/repositories/repository.dart';
import '../domain/models/category.dart';
import '../domain/models/debt.dart';
import '../domain/models/goal.dart';
import '../domain/models/movement.dart';
import 'providers.dart';

Repositories _repos(Ref ref) => ref.read(repositoriesProvider) ?? (throw StateError('No hay sesión iniciada'));

// Categoría automática (Deudas, Préstamos, Ahorro): se reutiliza la que ya exista con ese nombre.
Future<Category> ensureCategory(Ref ref, String name, MovementType type, int color, String icon) async {
  final existing = ref
      .read(categoriesProvider)
      .items
      .where((c) => c.type == type && c.name.toLowerCase() == name.toLowerCase())
      .firstOrNull;
  if (existing != null) return existing;
  return _repos(ref).categories.add(Category(id: '', name: name, type: type, color: color, icon: icon));
}

class DebtActions {
  DebtActions(this._ref);

  final Ref _ref;

  Future<Debt> add(Debt draft) => _repos(_ref).debts.add(draft);

  Future<void> update(Debt debt) => _repos(_ref).debts.update(debt);

  Future<void> remove(String id) => _repos(_ref).debts.remove(id);

  // Un préstamo nuevo puede registrar el dinero que entró en la cuenta.
  Future<void> addLoan(Debt draft, {int? receivedCents, String? receivedDate}) async {
    final created = await add(draft);
    if (receivedCents == null || receivedCents <= 0) return;
    final category = await ensureCategory(_ref, 'Préstamos', MovementType.income, 3, 'banco');
    await _repos(_ref).movements.add(
      Movement(
        id: '',
        type: MovementType.income,
        description: 'Préstamo: ${created.name}',
        categoryId: category.id,
        amountCents: receivedCents,
        date: receivedDate ?? today(),
        accountId: created.accountId,
        loanOf: created.id,
      ),
    );
  }

  // El plan nuevo sustituye al que ya hubiera para ese mes; con 0 € se quita.
  List<FinancingPlan> plansWithFinance(Debt debt, String month, int cents, int months) {
    final others = (debt.plans ?? const <FinancingPlan>[]).where((p) => p.source != month).toList();
    if (cents <= 0) return others;
    final label = monthName(month);
    return [
      ...others,
      FinancingPlan(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        name: 'Gastos de $label',
        totalCents: cents,
        months: months,
        startMonth: shiftMonth(month, 1),
        source: month,
      ),
    ];
  }

  Future<void> finance(Debt debt, String month, int cents, int months) => update(
    Debt.fromMap(debt.id, {...debt.toMap(), 'plans': plansWithFinance(debt, month, cents, months).map((p) => p.toMap()).toList()}),
  );

  Future<void> pay(Debt debt, int cents, {required bool recordExpense}) async {
    await update(debt.copyWith(balanceCents: debt.balanceCents - cents));
    if (!recordExpense) return;
    final category = await ensureCategory(_ref, 'Deudas', MovementType.expense, 3, 'banco');
    await _repos(_ref).movements.add(
      Movement(
        id: '',
        type: MovementType.expense,
        description: 'Pago de ${debt.name}',
        categoryId: category.id,
        amountCents: cents,
        date: today(),
        accountId: debt.accountId,
        debtId: debt.id,
      ),
    );
  }
}

final debtActionsProvider = Provider<DebtActions>(DebtActions.new);

class GoalActions {
  GoalActions(this._ref);

  final Ref _ref;

  Future<Goal> add(Goal draft) => _repos(_ref).goals.add(draft);

  Future<void> update(Goal goal) => _repos(_ref).goals.update(goal);

  Future<void> remove(String id) => _repos(_ref).goals.remove(id);

  Future<void> move(Goal goal, int cents, {required bool deposit, required bool recordMovement}) async {
    await update(goal.copyWith(savedCents: goal.savedCents + (deposit ? cents : -cents)));
    if (!recordMovement) return;
    final category = await ensureCategory(_ref, 'Ahorro', deposit ? MovementType.expense : MovementType.income, 0, 'hucha');
    await _repos(_ref).movements.add(
      Movement(
        id: '',
        type: deposit ? MovementType.expense : MovementType.income,
        description: '${deposit ? 'Aportación a' : 'Retirada de'} ${goal.name}',
        categoryId: category.id,
        amountCents: cents,
        date: today(),
        goalId: goal.id,
      ),
    );
  }
}

final goalActionsProvider = Provider<GoalActions>(GoalActions.new);
