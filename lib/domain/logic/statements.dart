import 'dart:math';

import '../../core/format/dates.dart';
import '../models/debt.dart';
import '../models/movement.dart';

// Port de lib/statements.ts de la web: los cargos de tarjeta y préstamos salen igual en las dos apps.
class Statement {
  const Statement({
    required this.month,
    required this.spent,
    required this.financed,
    required this.interest,
    required this.fixed,
    required this.toPay,
    required this.balanceAfter,
    required this.chargeOn,
    required this.due,
  });

  final String month;
  final int spent;
  final int financed;
  final int interest;
  final int fixed;
  // Lo que sale de la cuenta en la fecha de cobro.
  final int toPay;
  final int balanceAfter;
  final String chargeOn;
  final bool due;
}

const _maxMonths = 60;

String _pad(int n) => n.toString().padLeft(2, '0');

// Las tarjetas cobran el mes siguiente a las compras; el resto de deudas, en el propio mes.
String chargeDate(Debt debt, String month) {
  final base = debt.isCard ? shiftMonth(month, 1) : month;
  final day = min(debt.dueDay > 0 ? debt.dueDay : 1, daysInMonth(base));
  return '$base-${_pad(day)}';
}

int cardSpent(List<Movement> movements, String cardId, String month) => movements
    .where((m) => m.cardId == cardId && m.type == MovementType.expense && m.date.startsWith(month))
    .fold(0, (sum, m) => sum + m.amountCents);

int _monthsBetween(String from, String to) =>
    (int.parse(to.substring(0, 4)) - int.parse(from.substring(0, 4))) * 12 + int.parse(to.substring(5)) - int.parse(from.substring(5));

int planPayment(FinancingPlan plan, String month) {
  final index = _monthsBetween(plan.startMonth, month);
  if (index < 0 || index >= plan.months) return 0;
  final base = plan.totalCents ~/ plan.months;
  return index == plan.months - 1 ? plan.totalCents - base * (plan.months - 1) : base;
}

int planPaidCount(FinancingPlan plan, String month) => (_monthsBetween(plan.startMonth, month) + 1).clamp(0, plan.months);

int planRemaining(FinancingPlan plan, String month) {
  final source = plan.source;
  if (source != null && month.compareTo(source) < 0) return 0;
  final count = planPaidCount(plan, month);
  final base = plan.totalCents ~/ plan.months;
  return plan.totalCents - (count == plan.months ? plan.totalCents : base * count);
}

bool usesPlans(Debt debt) => debt.isCard && debt.plans != null;

int plansBalance(List<FinancingPlan> plans, String month) => plans.fold(0, (sum, p) => sum + planRemaining(p, month));

Statement statementFor(Debt debt, String month, int spent, String todayKey) {
  final chargeOn = chargeDate(debt, month);
  if (usesPlans(debt)) {
    final plans = debt.plans ?? const <FinancingPlan>[];
    final financed = plans.where((p) => p.source == month).fold(0, (sum, p) => sum + p.totalCents);
    final fixed = plans.fold(0, (sum, p) => sum + planPayment(p, month));
    final financedNow = min(financed, spent);
    return Statement(
      month: month,
      spent: spent,
      financed: financedNow,
      interest: 0,
      fixed: fixed,
      toPay: fixed + spent - financedNow,
      balanceAfter: plansBalance(plans, month),
      chargeOn: chargeOn,
      due: chargeOn.compareTo(todayKey) <= 0,
    );
  }
  final interest = (debt.balanceCents * debt.aprPercent / 1200).round();
  final owed = debt.balanceCents + interest;
  final fixed = min(debt.minPaymentCents, owed);
  return Statement(
    month: month,
    spent: spent,
    financed: 0,
    interest: interest,
    fixed: fixed,
    toPay: fixed + spent,
    balanceAfter: owed - fixed,
    chargeOn: chargeOn,
    due: chargeOn.compareTo(todayKey) <= 0,
  );
}

// Meses pendientes de liquidar, encadenados: la deuda que queda de uno es el punto de partida del siguiente.
List<Statement> statementsFor(Debt debt, List<Movement> movements, String todayKey) {
  final thisMonth = currentMonth();
  var month = shiftMonth(debt.closedThrough ?? shiftMonth(thisMonth, -1), 1);
  var running = debt;
  final list = <Statement>[];
  while (month.compareTo(thisMonth) <= 0 && list.length < _maxMonths) {
    final spent = debt.isCard ? cardSpent(movements, debt.id, month) : 0;
    final statement = statementFor(running, month, spent, todayKey);
    list.add(statement);
    running = running.copyWith(balanceCents: statement.balanceAfter);
    month = shiftMonth(month, 1);
  }
  return list;
}

// Meses que faltan para liquidar una deuda con pago fijo y los intereses que costará.
({int months, int interestCents})? payoff(int balanceCents, double aprPercent, int paymentCents) {
  if (balanceCents <= 0 || paymentCents <= 0) return null;
  var balance = balanceCents;
  var interestCents = 0;
  for (var months = 1; months <= 600; months++) {
    final interest = (balance * aprPercent / 1200).round();
    interestCents += interest;
    balance += interest - paymentCents;
    if (balance <= 0) return (months: months, interestCents: interestCents);
    if (interest >= paymentCents) return null;
  }
  return null;
}

// Cálculos de presentación que usan las pantallas.
class DebtView {
  DebtView(this.debt, List<Movement> movements, String todayKey)
    : upcoming = statementsFor(debt, movements, todayKey).where((s) => !s.due).toList();

  final Debt debt;
  final List<Statement> upcoming;

  int get unsettled => upcoming.fold(0, (sum, s) => sum + s.spent);

  int get used => debt.balanceCents + unsettled;

  double get usagePercent => debt.limitCents > 0 ? (used / debt.limitCents * 100).clamp(0, 100).toDouble() : 0;

  int get available => (debt.limitCents - used).clamp(0, 1 << 40);

  String get closedMonth => debt.closedThrough ?? shiftMonth(currentMonth(), -1);

  int get fixedMonthly => debt.isCard ? (upcoming.isEmpty ? 0 : upcoming.first.fixed) : debt.minPaymentCents;

  Statement? get next {
    final pending = upcoming.where((s) => s.toPay > 0).firstOrNull;
    if (pending != null || debt.isCard) return pending;
    final following = statementFor(debt, shiftMonth(closedMonth, 1), 0, today());
    return following.toPay > 0 ? following : null;
  }

  List<FinancingPlan> get activePlans => (debt.plans ?? const <FinancingPlan>[])
      .where((p) => planRemaining(p, closedMonth) > 0 || p.startMonth.compareTo(closedMonth) > 0)
      .toList();

  ({int months, int interestCents, String end})? get payoffInfo {
    if (debt.isCard) return null;
    final result = payoff(debt.balanceCents, debt.aprPercent, debt.minPaymentCents);
    if (result == null) return null;
    return (
      months: result.months,
      interestCents: result.interestCents,
      end: monthLabel(shiftMonth(shiftMonth(closedMonth, 1), result.months - 1)).toLowerCase(),
    );
  }
}
