import '../../core/format/dates.dart';
import '../models/space.dart';
import 'split.dart';

class MonthSummary {
  const MonthSummary({required this.month, required this.count, required this.totalCents, required this.transfers, required this.settled});

  final String month;
  final int count;
  final int totalCents;
  // Lo que aún falta por pagar entre los miembros ese mes.
  final List<Transfer> transfers;
  final bool settled;
}

List<SharedExpense> expensesOfMonth(List<SharedExpense> expenses, String month) => expenses.where((e) => monthOf(e.date) == month).toList();

MonthSummary summarizeMonth(List<SharedExpense> expenses, String month, List<String> memberIds) {
  final items = expensesOfMonth(expenses, month);
  final transfers = settlements(balances(items, memberIds));
  final spending = items.where((e) => e.payment == null).toList();
  return MonthSummary(
    month: month,
    count: spending.length,
    totalCents: spending.fold(0, (sum, e) => sum + e.amountCents),
    transfers: transfers,
    settled: spending.isNotEmpty && !items.any((e) => e.status == ExpenseStatus.pending),
  );
}

// Meses con gastos, del más reciente al más antiguo.
List<MonthSummary> monthSummaries(List<SharedExpense> expenses, List<String> memberIds) {
  final months = {for (final e in expenses) monthOf(e.date)}.toList()..sort((a, b) => b.compareTo(a));
  return [for (final month in months) summarizeMonth(expenses, month, memberIds)];
}

class PersonRow {
  const PersonRow({required this.id, required this.paidCents, required this.shareCents, required this.balanceCents});

  final String id;
  final int paidCents;
  final int shareCents;
  final int balanceCents;
}

// Lo que cada miembro ha puesto y le corresponde, y su saldo con lo que sigue por pagar.
List<PersonRow> personRows(List<SharedExpense> expenses, List<String> memberIds) {
  final balance = balances(expenses, memberIds);
  final spending = expenses.where((e) => e.payment == null).toList();
  return [
    for (final id in memberIds)
      PersonRow(
        id: id,
        paidCents: spending.where((e) => e.paidBy == id).fold(0, (sum, e) => sum + e.amountCents),
        shareCents: spending.fold(0, (sum, e) => sum + (e.split[id] ?? 0)),
        balanceCents: balance[id] ?? 0,
      ),
  ];
}

List<SharedExpense> expensesOfYear(List<SharedExpense> expenses, int year) => expenses.where((e) => e.date.startsWith('$year-')).toList();
