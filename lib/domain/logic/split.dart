import '../models/space.dart';

// Reparte en partes iguales; los céntimos sobrantes van a los primeros para que la suma cuadre exacta.
Map<String, int> equalSplit(int amountCents, List<String> memberIds) {
  if (memberIds.isEmpty) return {};
  final base = amountCents ~/ memberIds.length;
  final remainder = amountCents - base * memberIds.length;
  return {for (var i = 0; i < memberIds.length; i++) memberIds[i]: base + (i < remainder ? 1 : 0)};
}

int splitTotal(Map<String, int> split) => split.values.fold(0, (sum, cents) => sum + cents);

// Saldo por miembro: positivo = le deben, negativo = debe. Solo cuentan los gastos pendientes.
Map<String, int> balances(List<SharedExpense> expenses, List<String> memberIds) {
  final result = {for (final id in memberIds) id: 0};
  for (final expense in expenses) {
    if (expense.status != ExpenseStatus.pending) continue;
    if (expense.payment != null && expense.payment!.state != PaymentState.accepted) continue;
    result[expense.paidBy] = (result[expense.paidBy] ?? 0) + expense.amountCents;
    for (final entry in expense.split.entries) {
      result[entry.key] = (result[entry.key] ?? 0) - entry.value;
    }
  }
  return result;
}

class Transfer {
  const Transfer({required this.from, required this.to, required this.cents});

  final String from;
  final String to;
  final int cents;

  @override
  bool operator ==(Object other) => other is Transfer && other.from == from && other.to == to && other.cents == cents;

  @override
  int get hashCode => Object.hash(from, to, cents);
}

class _Pending {
  _Pending(this.id, this.cents);

  final String id;
  int cents;
}

// Propone el menor número razonable de pagos: el que más debe paga al que más le deben.
// El desempate por orden de aparición replica el orden estable de la web, para que las dos apps propongan lo mismo.
List<Transfer> settlements(Map<String, int> balance) {
  List<_Pending> sorted(bool Function(int) keep, int Function(int) cents) {
    final entries = balance.entries.where((e) => keep(e.value)).toList();
    final indexed = [for (var i = 0; i < entries.length; i++) (i, _Pending(entries[i].key, cents(entries[i].value)))];
    indexed.sort((a, b) {
      final byCents = b.$2.cents.compareTo(a.$2.cents);
      return byCents != 0 ? byCents : a.$1.compareTo(b.$1);
    });
    return [for (final item in indexed) item.$2];
  }

  final debtors = sorted((v) => v < 0, (v) => -v);
  final creditors = sorted((v) => v > 0, (v) => v);
  final transfers = <Transfer>[];

  var d = 0;
  var c = 0;
  while (d < debtors.length && c < creditors.length) {
    final cents = debtors[d].cents < creditors[c].cents ? debtors[d].cents : creditors[c].cents;
    if (cents > 0) transfers.add(Transfer(from: debtors[d].id, to: creditors[c].id, cents: cents));
    debtors[d].cents -= cents;
    creditors[c].cents -= cents;
    if (debtors[d].cents == 0) d++;
    if (creditors[c].cents == 0) c++;
  }
  return transfers;
}
