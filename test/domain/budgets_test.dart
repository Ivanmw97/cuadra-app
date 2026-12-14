import 'package:cuadra/domain/logic/budgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('en rango por debajo del umbral', () {
    final s = budgetStatus(5000, 10000);
    expect(s.tone, BudgetTone.good);
    expect(s.percent, 50);
    expect(s.remainingCents, 5000);
  });

  test('aviso al llegar al 80 %', () {
    expect(budgetStatus(8000, 10000).tone, BudgetTone.warn);
    expect(budgetStatus(10000, 10000).tone, BudgetTone.warn);
  });

  test('superado cuando se pasa del límite', () {
    final s = budgetStatus(12000, 10000);
    expect(s.tone, BudgetTone.bad);
    expect(s.remainingCents, -2000);
  });

  test('límite 0 no divide por cero', () {
    expect(budgetStatus(0, 0).percent, 0);
  });
}
