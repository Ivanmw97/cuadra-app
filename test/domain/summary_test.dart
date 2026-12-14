import 'package:cuadra/domain/logic/summary.dart';
import 'package:cuadra/domain/models/movement.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  final income = movement(id: 'i', type: MovementType.income, cents: 200000, date: '2026-12-01');
  final food = movement(id: 'f', cents: 5000, date: '2026-12-03', categoryId: 'food');
  final rent = movement(id: 'r', cents: 60000, date: '2026-12-05', categoryId: 'home');
  final transferOut = movement(id: 't1', cents: 30000, date: '2026-12-06', transferId: 'x');
  final transferIn = movement(id: 't2', type: MovementType.income, cents: 30000, date: '2026-12-06', transferId: 'x');
  final card = movement(id: 'c', cents: 10000, date: '2026-12-07', cardId: 'card');
  final statement = movement(id: 's', cents: 10000, date: '2026-12-20', statementOf: 'card');

  group('totals', () {
    test('suma ingresos y gastos reales', () {
      final t = totals([income, food, rent]);
      expect(t.income, 200000);
      expect(t.expense, 65000);
      expect(t.balance, 135000);
      expect(t.savingsRate, 68);
    });

    test('un traspaso no es ingreso ni gasto, pero mueve el saldo', () {
      final t = totals([income, transferOut, transferIn]);
      expect(t.income, 200000);
      expect(t.expense, 0);
      expect(t.balance, 200000);
    });

    test('el gasto con tarjeta cuenta al comprar y el cargo no vuelve a contar', () {
      final t = totals([card, statement]);
      expect(t.expense, 10000);
      expect(t.balance, -10000);
    });

    test('sin ingresos la tasa de ahorro es 0', () {
      expect(totals([food]).savingsRate, 0);
    });
  });

  test('inMonth filtra por mes', () {
    final other = movement(id: 'o', date: '2026-11-30');
    expect(inMonth([income, other], '2026-12'), [income]);
  });

  test('expensesByCategory ordena de mayor a menor y nombra las categorías', () {
    final rows = expensesByCategory([food, rent], [category(id: 'food', name: 'Comida'), category(id: 'home', name: 'Vivienda')]);
    expect(rows.map((r) => r.name), ['Vivienda', 'Comida']);
    expect(rows.first.cents, 60000);
  });

  test('una categoría borrada sale como Sin categoría', () {
    expect(expensesByCategory([food], const []).single.name, 'Sin categoría');
  });

  test('balanceSeries acumula día a día y no cuenta la tarjeta', () {
    final series = balanceSeries([income, food, card], '2026-12', 7);
    expect(series.length, 7);
    expect(series[0], 200000);
    expect(series[2], 195000);
    expect(series[6], 195000);
  });

  test('cumulativeByDay separa ingresos y gastos', () {
    final month = [income, food, rent, transferOut];
    expect(cumulativeByDay(month, income: false, days: 6).last, 65000);
    expect(cumulativeByDay(month, income: true, days: 6).last, 200000);
  });

  test('projectedBalance mantiene el ritmo de gasto', () {
    expect(projectedBalance(100000, 10000, 10, '2026-12'), 100000 - 31000);
    expect(projectedBalance(100000, 10000, 0, '2026-12'), 90000);
  });

  test('projectedBalanceFromHistory resta lo que se gastó el mes anterior a partir de ese día', () {
    final previous = [
      movement(id: 'p1', cents: 50000, date: '2026-11-02'),
      movement(id: 'p2', cents: 70000, date: '2026-11-20'),
    ];
    expect(projectedBalanceFromHistory(100000, previous, 10), 30000);
  });

  test('monthlyTotals devuelve un punto por mes pedido', () {
    final points = monthlyTotals([income, food], ['2026-11', '2026-12']);
    expect(points[0].income, 0);
    expect(points[1].income, 200000);
    expect(points[1].expense, 5000);
  });
}
