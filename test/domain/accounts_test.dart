import 'package:cuadra/domain/logic/accounts.dart';
import 'package:cuadra/domain/models/movement.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  final main = account(id: 'main', initial: 100000, main: true);
  final savings = account(id: 'sav', name: 'Ahorro', initial: 50000);
  final accounts = [main, savings];

  test('sin cuenta, el movimiento es de la principal', () {
    expect(accountIdOf(movement(), accounts), 'main');
    expect(accountIdOf(movement(accountId: 'sav'), accounts), 'sav');
  });

  test('si ninguna es principal se usa la primera', () {
    expect(mainAccountId([account(id: 'x'), account(id: 'y')]), 'x');
  });

  test('balanceOf suma el saldo inicial y los movimientos de la cuenta', () {
    final movements = [
      movement(id: '1', type: MovementType.income, cents: 20000),
      movement(id: '2', cents: 5000),
      movement(id: '3', cents: 7000, accountId: 'sav'),
    ];
    expect(balanceOf(main, accounts, movements), 115000);
    expect(balanceOf(savings, accounts, movements), 43000);
  });

  test('una compra con tarjeta no mueve la cuenta', () {
    expect(balanceOf(main, accounts, [movement(cardId: 'k')]), 100000);
  });

  test('upTo ignora los movimientos posteriores', () {
    final movements = [movement(date: '2026-12-10'), movement(id: '2', date: '2026-12-20')];
    expect(balanceOf(main, accounts, movements, upTo: '2026-12-15'), 99000);
  });

  test('totalBalance deja fuera las cuentas archivadas', () {
    final archived = account(id: 'old', initial: 99999, archived: true);
    expect(totalBalance([main, savings, archived], const []), 150000);
  });

  test('initialFor ajusta el saldo inicial para llegar al saldo actual', () {
    final movements = [movement(cents: 5000)];
    final initial = initialFor(80000, main, accounts, movements, '2026-12-31');
    expect(initial, 85000);
    expect(balanceOf(main.copyWith(initialCents: initial), accounts, movements), 80000);
  });

  test('filterByAccount quita las compras con tarjeta', () {
    final movements = [movement(id: '1'), movement(id: '2', accountId: 'sav'), movement(id: '3', cardId: 'k')];
    expect(filterByAccount(movements, accounts, 'main').map((m) => m.id), ['1']);
    expect(filterByAccount(movements, accounts, null).length, 3);
  });
}
