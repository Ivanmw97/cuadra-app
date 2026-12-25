import 'package:cuadra/data/repositories/memory_repository.dart';
import 'package:cuadra/data/repositories/repository.dart';
import 'package:cuadra/domain/models/account.dart';
import 'package:cuadra/domain/models/movement.dart';
import 'package:cuadra/providers/actions.dart';
import 'package:cuadra/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

// Los providers de datos son streams: hay que dejarles emitir antes de leer.
Future<void> settle(ProviderContainer container) async {
  await container.read(accountsProvider.future);
  await container.read(movementsProvider.future);
  await container.read(categoriesProvider.future);
  await Future<void>.delayed(Duration.zero);
}

ProviderContainer containerWith(Repositories repos) {
  final container = ProviderContainer(overrides: [repositoriesProvider.overrideWithValue(repos)]);
  addTearDown(container.dispose);
  container
    ..listen(accountsProvider, (_, _) {})
    ..listen(movementsProvider, (_, _) {})
    ..listen(categoriesProvider, (_, _) {});
  return container;
}

void main() {
  group('MovementActions', () {
    test('borrar un traspaso borra las dos mitades y restore las devuelve', () async {
      final repos = memoryRepositories(
        movements: [
          movement(id: 'out', transferId: 't', accountId: 'a1'),
          movement(id: 'in', type: MovementType.income, transferId: 't', accountId: 'a2'),
          movement(id: 'other'),
        ],
      );
      final container = containerWith(repos);
      await settle(container);

      final actions = container.read(movementActionsProvider);
      final removed = await actions.remove('out');
      expect(removed.map((m) => m.id), unorderedEquals(['out', 'in']));
      expect((repos.movements as MemoryRepository<Movement>).items.map((m) => m.id), ['other']);

      await actions.restore(removed);
      expect((repos.movements as MemoryRepository<Movement>).items.length, 3);
    });

    test('los movimientos de espacios no se pueden restaurar', () {
      final container = containerWith(memoryRepositories());
      final actions = container.read(movementActionsProvider);
      expect(actions.canRestore([movement()]), isTrue);
      expect(
        actions.canRestore([
          const Movement(
            id: 'x',
            type: MovementType.expense,
            description: '',
            categoryId: '',
            amountCents: 1,
            date: '2026-01-01',
            spaceId: 's',
          ),
        ]),
        isFalse,
      );
    });
  });

  group('AccountActions', () {
    test('setMain deja una única cuenta principal', () async {
      final repos = memoryRepositories(
        accounts: [
          account(id: 'a', main: true),
          account(id: 'b'),
        ],
      );
      final container = containerWith(repos);
      await settle(container);

      await container.read(accountActionsProvider).setMain('b');
      final items = (repos.accounts as MemoryRepository<Account>).items;
      expect(items.where((a) => a.main).map((a) => a.id), ['b']);
    });

    test('borrar una cuenta pasa sus movimientos a la elegida', () async {
      final repos = memoryRepositories(
        accounts: [
          account(id: 'main', main: true),
          account(id: 'old'),
        ],
        movements: [
          movement(id: '1', accountId: 'old'),
          movement(id: '2'),
        ],
      );
      final container = containerWith(repos);
      await settle(container);

      final old = (repos.accounts as MemoryRepository<Account>).items.firstWhere((a) => a.id == 'old');
      await container.read(accountActionsProvider).remove(old, moveToId: 'main');

      expect((repos.accounts as MemoryRepository<Account>).items.map((a) => a.id), ['main']);
      final moved = (repos.movements as MemoryRepository<Movement>).items.firstWhere((m) => m.id == '1');
      expect(moved.accountId, isNull);
    });

    test('borrar la principal traspasa ese papel a la cuenta destino', () async {
      final repos = memoryRepositories(
        accounts: [
          account(id: 'main', main: true),
          account(id: 'other'),
        ],
        movements: [movement(id: '1')],
      );
      final container = containerWith(repos);
      await settle(container);

      final main = (repos.accounts as MemoryRepository<Account>).items.firstWhere((a) => a.id == 'main');
      await container.read(accountActionsProvider).remove(main, moveToId: 'other');

      final left = (repos.accounts as MemoryRepository<Account>).items.single;
      expect(left.id, 'other');
      expect(left.main, isTrue);
    });

    test('un traspaso crea dos movimientos con el mismo transferId', () async {
      final repos = memoryRepositories(
        accounts: [
          account(id: 'a', main: true),
          account(id: 'b', name: 'Ahorro'),
        ],
      );
      final container = containerWith(repos);
      await settle(container);

      final accounts = (repos.accounts as MemoryRepository<Account>).items;
      final ok = await container.read(accountActionsProvider).transfer(from: accounts[0], to: accounts[1], cents: 2500, date: '2026-12-10');
      expect(ok, isTrue);

      final movements = (repos.movements as MemoryRepository<Movement>).items;
      expect(movements.length, 2);
      expect(movements[0].transferId, movements[1].transferId);
      expect(movements.firstWhere((m) => m.isIncome).accountId, 'b');
      expect(movements.firstWhere((m) => !m.isIncome).accountId, 'a');
    });
  });

  group('CategoryActions', () {
    test('ensure reutiliza la categoría si ya existe', () async {
      final repos = memoryRepositories(
        categories: [category(id: 'c', name: 'Traspasos')],
      );
      final container = containerWith(repos);
      await settle(container);

      final found = await container.read(categoryActionsProvider).ensure('traspasos', MovementType.expense, 4);
      expect(found.id, 'c');
    });
  });
}
