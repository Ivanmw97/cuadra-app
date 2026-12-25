import 'package:cuadra/data/repositories/memory_repository.dart';
import 'package:cuadra/data/repositories/repository.dart';
import 'package:cuadra/data/repositories/spaces_repository.dart';
import 'package:cuadra/data/services/auth_service.dart';
import 'package:cuadra/domain/models/movement.dart';
import 'package:cuadra/domain/models/space.dart';
import 'package:cuadra/providers/providers.dart';
import 'package:cuadra/providers/space_actions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const ana = SpaceMember(name: 'ana', email: 'ana@x.com');
const luis = SpaceMember(name: 'luis', email: 'luis@x.com');

void main() {
  late MemorySpacesRepository spaces;
  late Repositories repos;
  late ProviderContainer container;

  Future<void> boot(String userId, String email) async {
    repos = memoryRepositories();
    container = ProviderContainer(
      overrides: [
        repositoriesProvider.overrideWithValue(repos),
        spacesRepositoryProvider.overrideWithValue(spaces),
        authStateProvider.overrideWith((ref) => Stream.value(AppUser(id: userId, email: email))),
      ],
    );
    addTearDown(container.dispose);
    container
      ..listen(authStateProvider, (_, _) {})
      ..listen(movementsProvider, (_, _) {})
      ..listen(categoriesProvider, (_, _) {});
    await container.read(authStateProvider.future);
    await container.read(movementsProvider.future);
    await container.read(categoriesProvider.future);
  }

  setUp(() => spaces = MemorySpacesRepository());

  List<Movement> myMovements() => (repos.movements as MemoryRepository<Movement>).items;

  Future<Space> sharedSpace() async {
    final space = await spaces.create(name: 'Piso', ownerId: 'ana', owner: ana, look: const SpaceLook());
    await spaces.accept(space.id, 'luis', luis);
    return spaces.spaces.single;
  }

  test('un gasto compartido se reparte a partes iguales y se enlaza con mi movimiento', () async {
    final space = await sharedSpace();
    await boot('ana', 'ana@x.com');
    final expense = await container
        .read(spaceActionsProvider)
        .addShared(
          space,
          Movement(id: '', type: MovementType.expense, description: 'Luz', categoryId: 'c1', amountCents: 1001, date: '2026-12-01'),
        );

    expect(spaces.expensesOf(space.id).single.split, {'ana': 501, 'luis': 500});
    final linked = myMovements().single;
    expect(linked.spaceId, space.id);
    expect(linked.spaceExpenseId, expense.id);
  });

  test('borrar un gasto compartido borra también mi movimiento enlazado', () async {
    final space = await sharedSpace();
    await boot('ana', 'ana@x.com');
    final actions = container.read(spaceActionsProvider);
    final expense = await actions.addShared(
      space,
      Movement(id: '', type: MovementType.expense, description: 'Luz', categoryId: 'c1', amountCents: 1000, date: '2026-12-01'),
    );
    await container.read(movementsProvider.future);
    await Future<void>.delayed(Duration.zero);

    await actions.removeExpense(space.id, expense.id);
    expect(spaces.expensesOf(space.id), isEmpty);
    expect(myMovements(), isEmpty);
  });

  test('pagar a alguien sale ya de mi cuenta pero no cuenta hasta que lo acepta', () async {
    final space = await sharedSpace();
    await boot('luis', 'luis@x.com');
    await container.read(spaceActionsProvider).addOutgoingPayment(space, 'ana', 4000, '2026-12-10');

    final payment = spaces.expensesOf(space.id).single;
    expect(payment.payment!.state, PaymentState.proposed);
    expect(payment.paidBy, 'luis');
    expect(myMovements().single.type, MovementType.expense);
  });

  test('quien recibe acepta el pago y le entra como ingreso', () async {
    final space = await sharedSpace();
    final payment = await spaces.addExpense(
      space.id,
      const SharedExpense(
        id: '',
        description: 'Pago a ana',
        amountCents: 4000,
        paidBy: 'luis',
        date: '2026-12-10',
        split: {'ana': 4000},
        payment: SharedPayment(to: 'ana', state: PaymentState.proposed),
      ),
    );
    await boot('ana', 'ana@x.com');
    await container.read(spaceActionsProvider).acceptPayment(space, payment);

    expect(spaces.expensesOf(space.id).single.payment!.state, PaymentState.accepted);
    expect(myMovements().single.type, MovementType.income);
    expect(myMovements().single.amountCents, 4000);
  });

  test('rechazar un pago no mueve mi cuenta', () async {
    final space = await sharedSpace();
    final payment = await spaces.addExpense(
      space.id,
      const SharedExpense(
        id: '',
        description: 'Pago a ana',
        amountCents: 4000,
        paidBy: 'luis',
        date: '2026-12-10',
        split: {'ana': 4000},
        payment: SharedPayment(to: 'ana', state: PaymentState.proposed),
      ),
    );
    await boot('ana', 'ana@x.com');
    await container.read(spaceActionsProvider).rejectPayment(space, payment);

    expect(spaces.expensesOf(space.id).single.payment!.state, PaymentState.rejected);
    expect(myMovements(), isEmpty);
  });

  test('marcar el mes como pagado refleja solo mi parte y no repite al volver a pulsar', () async {
    final space = await sharedSpace();
    await spaces.addExpense(
      space.id,
      const SharedExpense(
        id: '',
        description: 'Alquiler',
        amountCents: 8000,
        paidBy: 'ana',
        date: '2026-12-01',
        split: {'ana': 4000, 'luis': 4000},
      ),
    );
    await boot('ana', 'ana@x.com');
    final actions = container.read(spaceActionsProvider);

    await actions.markPaid(space, spaces.expensesOf(space.id), reflect: true, date: '2026-12-15');
    final reimbursement = myMovements().single;
    expect(reimbursement.type, MovementType.income);
    expect(reimbursement.amountCents, 4000);
    expect(spaces.expensesOf(space.id).single.status, ExpenseStatus.paid);

    await actions.markPaid(space, spaces.expensesOf(space.id), reflect: true, date: '2026-12-15');
    expect(myMovements(), hasLength(1));
  });
}
