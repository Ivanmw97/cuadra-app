enum BudgetTone { good, warn, bad }

class BudgetStatus {
  const BudgetStatus({required this.percent, required this.tone, required this.label, required this.remainingCents});

  final int percent;
  final BudgetTone tone;
  final String label;
  final int remainingCents;
}

const alertThreshold = 80;

BudgetStatus budgetStatus(int spentCents, int limitCents) {
  final percent = limitCents > 0 ? ((spentCents / limitCents) * 100).round() : 0;
  final remaining = limitCents - spentCents;
  if (spentCents > limitCents) {
    return BudgetStatus(percent: percent, tone: BudgetTone.bad, label: 'Superado', remainingCents: remaining);
  }
  if (percent >= alertThreshold) {
    return BudgetStatus(percent: percent, tone: BudgetTone.warn, label: 'Casi al límite', remainingCents: remaining);
  }
  return BudgetStatus(percent: percent, tone: BudgetTone.good, label: 'En rango', remainingCents: remaining);
}
