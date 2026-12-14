import '../models/account.dart';
import '../models/movement.dart';

Account? mainAccount(List<Account> accounts) {
  for (final account in accounts) {
    if (account.main) return account;
  }
  return accounts.isEmpty ? null : accounts.first;
}

String? mainAccountId(List<Account> accounts) => mainAccount(accounts)?.id;

// Los movimientos sin cuenta pertenecen a la principal.
String? accountIdOf(Movement m, List<Account> accounts) => m.accountId ?? mainAccountId(accounts);

// Un gasto con tarjeta no sale de ninguna cuenta hasta que se cobra la tarjeta.
int cashDelta(Movement m) {
  if (m.isIncome) return m.amountCents;
  return m.cardId != null ? 0 : -m.amountCents;
}

int balanceOf(Account account, List<Account> accounts, List<Movement> movements, {String? upTo}) {
  var balance = account.initialCents;
  for (final m in movements) {
    if (upTo != null && m.date.compareTo(upTo) > 0) continue;
    if (accountIdOf(m, accounts) == account.id) balance += cashDelta(m);
  }
  return balance;
}

// Suma de todas las cuentas activas; con `upTo` es el saldo al final de ese día.
int totalBalance(List<Account> accounts, List<Movement> movements, {String? upTo}) {
  final active = accounts.where((a) => !a.archived).toList();
  final ids = {for (final a in active) a.id};
  var total = active.fold<int>(0, (sum, a) => sum + a.initialCents);
  for (final m in movements) {
    if (upTo != null && m.date.compareTo(upTo) > 0) continue;
    final id = accountIdOf(m, accounts);
    if (id != null && ids.contains(id)) total += cashDelta(m);
  }
  return total;
}

// Saldo inicial que hace que la cuenta tenga `currentCents` hoy.
int initialFor(int currentCents, Account account, List<Account> accounts, List<Movement> movements, String upTo) {
  return currentCents - balanceOf(account.copyWith(initialCents: 0), accounts, movements, upTo: upTo);
}

// Vista por cuenta: las compras con tarjeta no tocan ninguna hasta su cargo.
List<Movement> filterByAccount(List<Movement> movements, List<Account> accounts, String? accountId) {
  if (accountId == null) return movements;
  return movements.where((m) => m.cardId == null && accountIdOf(m, accounts) == accountId).toList();
}
