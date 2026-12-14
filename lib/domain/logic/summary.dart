import '../../core/format/dates.dart';
import '../models/category.dart';
import '../models/movement.dart';

List<Movement> inMonth(List<Movement> movements, String month) =>
    movements.where((m) => monthOf(m.date) == month).toList();

// Traspasos, préstamos recibidos y reembolsos de espacios mueven dinero, pero no son ingresos ni gastos.
bool isMovementOfMoney(Movement m) => m.transferId != null || m.loanOf != null || (m.isIncome && m.spaceId != null);

// Un gasto con tarjeta cuenta al comprar; el cargo mensual de la tarjeta no es un gasto nuevo.
bool isSpending(Movement m) => !m.isIncome && m.statementOf == null && !isMovementOfMoney(m);

bool isCashOut(Movement m) => !m.isIncome && m.cardId == null;

class Totals {
  const Totals({required this.income, required this.expense, required this.balance, required this.savingsRate});

  final int income;
  final int expense;
  final int balance;
  final int savingsRate;
}

Totals totals(List<Movement> movements) {
  var income = 0;
  var cashIn = 0;
  var expense = 0;
  var cashOut = 0;
  for (final m in movements) {
    if (m.isIncome) cashIn += m.amountCents;
    if (m.isIncome && !isMovementOfMoney(m)) income += m.amountCents;
    if (isSpending(m)) expense += m.amountCents;
    if (isCashOut(m)) cashOut += m.amountCents;
  }
  final rate = income > 0 ? (((income - expense) / income) * 100).round() : 0;
  return Totals(income: income, expense: expense, balance: cashIn - cashOut, savingsRate: rate);
}

class CategoryTotal {
  const CategoryTotal({required this.categoryId, required this.name, required this.color, required this.cents});

  final String categoryId;
  final String name;
  final int color;
  final int cents;
}

List<CategoryTotal> expensesByCategory(List<Movement> movements, List<Category> categories) {
  final sums = spentByCategory(movements);
  final rows = sums.entries.map((entry) {
    final category = categories.where((c) => c.id == entry.key).firstOrNull;
    return CategoryTotal(
      categoryId: entry.key,
      name: category?.name ?? 'Sin categoría',
      color: category?.color ?? 4,
      cents: entry.value,
    );
  }).toList();
  rows.sort((a, b) => b.cents.compareTo(a.cents));
  return rows;
}

Map<String, int> spentByCategory(List<Movement> movements) {
  final sums = <String, int>{};
  for (final m in movements) {
    if (isSpending(m)) sums[m.categoryId] = (sums[m.categoryId] ?? 0) + m.amountCents;
  }
  return sums;
}

// Saldo acumulado al final de cada día del mes, hasta `lastDay`.
List<int> balanceSeries(List<Movement> movements, String month, int lastDay) {
  final delta = List<int>.filled(lastDay, 0);
  for (final m in inMonth(movements, month)) {
    final day = int.parse(m.date.substring(8, 10));
    if (day <= lastDay && (m.isIncome || isCashOut(m))) {
      delta[day - 1] += m.isIncome ? m.amountCents : -m.amountCents;
    }
  }
  var running = 0;
  return [for (final d in delta) running += d];
}

// Estima el saldo a fin de mes manteniendo el ritmo de gasto de lo que va de mes.
int projectedBalance(int income, int expense, int elapsedDays, String month) {
  if (elapsedDays <= 0) return income - expense;
  final projectedExpense = ((expense / elapsedDays) * daysInMonth(month)).round();
  return income - (projectedExpense > expense ? projectedExpense : expense);
}

// Con historial se estima el resto del mes con lo que se gastó en esos mismos días el mes anterior, que respeta gastos grandes como el alquiler.
int projectedBalanceFromHistory(int balance, List<Movement> previousMonth, int elapsedDays) {
  final remaining = previousMonth
      .where((m) => isCashOut(m) && m.statementOf == null && int.parse(m.date.substring(8, 10)) > elapsedDays)
      .fold<int>(0, (sum, m) => sum + m.amountCents);
  return balance - remaining;
}

class MonthPoint {
  const MonthPoint({required this.month, required this.income, required this.expense});

  final String month;
  final int income;
  final int expense;
}

List<MonthPoint> monthlyTotals(List<Movement> movements, List<String> months) => [
      for (final month in months)
        () {
          final t = totals(inMonth(movements, month));
          return MonthPoint(month: month, income: t.income, expense: t.expense);
        }(),
    ];

// Suma acumulada día a día de ingresos o gastos reales del mes, para las minigráficas.
List<int> cumulativeByDay(List<Movement> movements, {required bool income, required int days}) {
  final perDay = List<int>.filled(days, 0);
  for (final m in movements) {
    final day = int.parse(m.date.substring(8, 10));
    if (m.isIncome == income && m.statementOf == null && !isMovementOfMoney(m) && day <= days) {
      perDay[day - 1] += m.amountCents;
    }
  }
  var run = 0;
  return [for (final v in perDay) run += v];
}
