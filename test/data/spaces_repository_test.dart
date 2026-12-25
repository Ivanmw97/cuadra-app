import 'package:cuadra/data/repositories/spaces_repository.dart';
import 'package:cuadra/domain/models/space.dart';
import 'package:flutter_test/flutter_test.dart';

const ana = SpaceMember(name: 'ana', email: 'ana@x.com');
const luis = SpaceMember(name: 'luis', email: 'luis@x.com');

void main() {
  late MemorySpacesRepository repo;

  setUp(() => repo = MemorySpacesRepository());

  Future<Space> newSpace() => repo.create(
    name: 'Piso',
    ownerId: 'ana',
    owner: ana,
    look: const SpaceLook(kind: SpaceKind.ongoing),
  );

  test('crear deja al creador como único miembro y dueño', () async {
    final space = await newSpace();
    expect(space.memberIds, ['ana']);
    expect(space.ownerId, 'ana');
    expect(space.kind, SpaceKind.ongoing);
    expect(await repo.watchMine('ana').first, hasLength(1));
    expect(await repo.watchMine('luis').first, isEmpty);
  });

  test('una invitación aparece al invitado, que la acepta y pasa a ser miembro', () async {
    final space = await newSpace();
    await repo.invite(space.id, 'Luis@X.com');
    expect((await repo.watchInvites('luis@x.com').first).single.id, space.id);

    await repo.accept(space.id, 'luis', luis);
    expect(await repo.watchInvites('luis@x.com').first, isEmpty);
    final mine = (await repo.watchMine('luis').first).single;
    expect(mine.memberIds, ['ana', 'luis']);
    expect(mine.nameOf('luis'), 'luis');
  });

  test('rechazar o cancelar quita la invitación sin añadir miembro', () async {
    final space = await newSpace();
    await repo.invite(space.id, 'luis@x.com');
    await repo.decline(space.id, 'luis@x.com');
    expect(await repo.watchInvites('luis@x.com').first, isEmpty);
    expect(await repo.watchMine('luis').first, isEmpty);
  });

  test('invitar dos veces al mismo correo no lo duplica', () async {
    final space = await newSpace();
    await repo.invite(space.id, 'luis@x.com');
    await repo.invite(space.id, 'LUIS@x.com');
    expect(repo.spaces.single.invitedEmails, ['luis@x.com']);
  });

  test('quien sale conserva su ficha y el dueño pasa al siguiente', () async {
    final space = await newSpace();
    await repo.accept(space.id, 'luis', luis);
    await repo.leave(repo.spaces.single, 'ana');
    final left = repo.spaces.single;
    expect(left.memberIds, ['luis']);
    expect(left.ownerId, 'luis');
    expect(left.nameOf('ana'), 'ana');
  });

  test('borrar el espacio borra sus gastos', () async {
    final space = await newSpace();
    await repo.addExpense(
      space.id,
      const SharedExpense(id: '', description: 'Luz', amountCents: 1000, paidBy: 'ana', date: '2026-12-01', split: {'ana': 1000}),
    );
    await repo.remove(space.id);
    expect(repo.spaces, isEmpty);
    expect(repo.expensesOf(space.id), isEmpty);
  });

  test('los gastos conservan reparto, pago y notas al guardarse', () async {
    final space = await newSpace();
    final created = await repo.addExpense(
      space.id,
      const SharedExpense(
        id: '',
        description: 'Pago a luis',
        amountCents: 500,
        paidBy: 'ana',
        date: '2026-12-02',
        split: {'luis': 500},
        notes: 'bizum',
        payment: SharedPayment(to: 'luis', state: PaymentState.proposed),
      ),
    );
    final read = (await repo.watchExpenses(space.id).first).single;
    expect(read.id, created.id);
    expect(read.split, {'luis': 500});
    expect(read.notes, 'bizum');
    expect(read.payment!.state, PaymentState.proposed);

    await repo.updateExpense(space.id, read.copyWith(status: ExpenseStatus.paid));
    expect(repo.expensesOf(space.id).single.status, ExpenseStatus.paid);
  });

  test('sin campos opcionales no se escribe null', () {
    final data = SharedExpense.codec.toMap(
      const SharedExpense(id: 'x', description: 'a', amountCents: 1, paidBy: 'ana', date: '2026-12-01', split: {'ana': 1}),
    );
    expect(data.containsKey('notes'), isFalse);
    expect(data.containsKey('payment'), isFalse);
    expect(data.values.contains(null), isFalse);
  });

  test('un espacio sin kind se trata como proyecto', () {
    expect(
      Space.codec.fromMap('s', {
        'name': 'Viaje',
        'ownerId': 'a',
        'memberIds': ['a'],
      }).kind,
      SpaceKind.project,
    );
  });
}
