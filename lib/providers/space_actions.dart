import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format/dates.dart';
import '../data/repositories/spaces_repository.dart';
import '../domain/logic/split.dart';
import '../domain/models/movement.dart';
import '../domain/models/space.dart';
import 'finance_actions.dart';
import 'providers.dart';

const _spacesCategory = 'Espacios compartidos';

// Une lo que se hace en un espacio con las cuentas personales: la parte privada de cada miembro vive en su `users/{uid}`.
class SpaceActions {
  SpaceActions(this._ref);

  final Ref _ref;

  SpacesRepository get _spaces => _ref.read(spacesRepositoryProvider) ?? (throw StateError('No hay sesión iniciada'));

  ({String id, SpaceMember member}) get _me {
    final user = _ref.read(authStateProvider).value ?? (throw StateError('No hay sesión iniciada'));
    final email = user.email.toLowerCase();
    return (id: user.id, member: SpaceMember(name: email.split('@').first, email: email));
  }

  Future<Space> create(String name, SpaceLook look) {
    final me = _me;
    return _spaces.create(name: name.trim(), ownerId: me.id, owner: me.member, look: look);
  }

  Future<void> setLook(String spaceId, SpaceLook look) => _spaces.setLook(spaceId, look);

  Future<void> invite(String spaceId, String email) => _spaces.invite(spaceId, email.trim());

  Future<void> cancelInvite(String spaceId, String email) => _spaces.cancelInvite(spaceId, email);

  Future<void> accept(Space space) {
    final me = _me;
    return _spaces.accept(space.id, me.id, me.member);
  }

  Future<void> decline(Space space) => _spaces.decline(space.id, _me.member.email);

  Future<void> leave(Space space) => _spaces.leave(space, _me.id);

  Future<void> remove(String spaceId) => _spaces.remove(spaceId);

  Movement? linkedTo(String expenseId) => _ref.read(movementsProvider).items.where((m) => m.spaceExpenseId == expenseId).firstOrNull;

  // El gasto se apunta en el espacio (a partes iguales, pagado por mí) y en mi cuenta, enlazados; si falla lo segundo se deshace lo primero.
  Future<SharedExpense> addShared(Space space, Movement draft) async {
    final expense = await _spaces.addExpense(
      space.id,
      SharedExpense(
        id: '',
        description: draft.description,
        amountCents: draft.amountCents,
        paidBy: _me.id,
        date: draft.date,
        split: equalSplit(draft.amountCents, space.memberIds),
      ),
    );
    await _addLinked(space.id, expense.id, draft.copyWith(spaceId: space.id, spaceExpenseId: expense.id));
    return expense;
  }

  // Gasto escrito desde el espacio: se refleja en mi cuenta con la categoría automática de espacios.
  Future<SharedExpense> addExpense(Space space, {required String description, required int cents, required String date}) async {
    final category = await ensureCategory(_ref, _spacesCategory, MovementType.expense, 5, 'familia');
    return addShared(
      space,
      Movement(id: '', type: MovementType.expense, description: description, categoryId: category.id, amountCents: cents, date: date),
    );
  }

  Future<void> _addLinked(String spaceId, String expenseId, Movement movement) async {
    try {
      await _ref.read(repositoriesProvider)!.movements.add(movement);
    } catch (_) {
      await _spaces.removeExpense(spaceId, expenseId);
      rethrow;
    }
  }

  Future<void> removeExpense(String spaceId, String expenseId) async {
    await _spaces.removeExpense(spaceId, expenseId);
    final linked = linkedTo(expenseId);
    if (linked != null) await _ref.read(repositoriesProvider)!.movements.remove(linked.id);
  }

  Future<void> setStatus(String spaceId, SharedExpense expense, ExpenseStatus status) =>
      _spaces.updateExpense(spaceId, expense.copyWith(status: status));

  // Marca como pagado lo pendiente de un periodo; con `reflect` apunta en mi cuenta solo mi parte de la liquidación.
  Future<void> markPaid(Space space, List<SharedExpense> expenses, {bool reflect = false, String? date}) async {
    final pending = expenses.where((e) => e.status == ExpenseStatus.pending).toList();
    if (reflect) await reflectSettlement(space, settlements(balances(pending, space.memberIds)), date ?? today());
    for (final expense in pending) {
      await setStatus(space.id, expense, ExpenseStatus.paid);
    }
  }

  // Lo que me devuelven entra en mi cuenta y lo que pago sale; el resto de transferencias no me afectan.
  Future<void> reflectSettlement(Space space, List<Transfer> transfers, String date) async {
    final me = _me.id;
    final movements = _ref.read(repositoriesProvider)!.movements;
    for (final t in transfers.where((t) => t.from == me || t.to == me)) {
      final incoming = t.to == me;
      final type = incoming ? MovementType.income : MovementType.expense;
      final category = await ensureCategory(_ref, _spacesCategory, type, 5, 'familia');
      await movements.add(
        Movement(
          id: '',
          type: type,
          description: incoming ? 'Reembolso de ${space.nameOf(t.from)} · ${space.name}' : 'Pago a ${space.nameOf(t.to)} · ${space.name}',
          categoryId: category.id,
          amountCents: t.cents,
          date: date,
          spaceId: space.id,
        ),
      );
    }
  }

  // Me han pagado y lo apunto yo: cuenta ya y entra en mi cuenta como reembolso.
  Future<void> addIncomingPayment(Space space, String fromId, int cents, String date) async {
    final me = _me.id;
    final from = space.nameOf(fromId);
    final category = await ensureCategory(_ref, _spacesCategory, MovementType.income, 5, 'familia');
    final expense = await _spaces.addExpense(
      space.id,
      SharedExpense(
        id: '',
        description: 'Pago de $from',
        amountCents: cents,
        paidBy: fromId,
        date: date,
        split: {me: cents},
        payment: SharedPayment(to: me, state: PaymentState.accepted),
      ),
    );
    await _addLinked(
      space.id,
      expense.id,
      _paymentMovement(space, expense, MovementType.income, 'Pago de $from · ${space.name}', category.id),
    );
  }

  // Pago yo: sale ya de mi cuenta, pero no cuenta en el espacio hasta que quien lo recibe lo acepte.
  Future<void> addOutgoingPayment(Space space, String toId, int cents, String date) async {
    final to = space.nameOf(toId);
    final category = await ensureCategory(_ref, _spacesCategory, MovementType.expense, 5, 'familia');
    final expense = await _spaces.addExpense(
      space.id,
      SharedExpense(
        id: '',
        description: 'Pago a $to',
        amountCents: cents,
        paidBy: _me.id,
        date: date,
        split: {toId: cents},
        payment: SharedPayment(to: toId, state: PaymentState.proposed),
      ),
    );
    await _addLinked(
      space.id,
      expense.id,
      _paymentMovement(space, expense, MovementType.expense, 'Pago a $to · ${space.name}', category.id),
    );
  }

  Movement _paymentMovement(Space space, SharedExpense expense, MovementType type, String description, String categoryId) => Movement(
    id: '',
    type: type,
    description: description,
    categoryId: categoryId,
    amountCents: expense.amountCents,
    date: expense.date,
    spaceId: space.id,
    spaceExpenseId: expense.id,
  );

  // Quien recibe acepta el pago propuesto: pasa a contar y entra en su cuenta.
  Future<void> acceptPayment(Space space, SharedExpense expense) async {
    final payment = expense.payment ?? (throw StateError('El gasto no es un pago'));
    final category = await ensureCategory(_ref, _spacesCategory, MovementType.income, 5, 'familia');
    await _spaces.updateExpense(
      space.id,
      expense.copyWith(
        payment: SharedPayment(to: payment.to, state: PaymentState.accepted),
      ),
    );
    await _ref
        .read(repositoriesProvider)!
        .movements
        .add(_paymentMovement(space, expense, MovementType.income, 'Pago de ${space.nameOf(expense.paidBy)} · ${space.name}', category.id));
  }

  Future<void> rejectPayment(Space space, SharedExpense expense) {
    final payment = expense.payment ?? (throw StateError('El gasto no es un pago'));
    return _spaces.updateExpense(
      space.id,
      expense.copyWith(
        payment: SharedPayment(to: payment.to, state: PaymentState.rejected),
      ),
    );
  }
}

final spaceActionsProvider = Provider<SpaceActions>(SpaceActions.new);
