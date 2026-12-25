import '../../domain/models/account.dart';
import '../../domain/models/budget.dart';
import '../../domain/models/category.dart';
import '../../domain/models/debt.dart';
import '../../domain/models/entity.dart';
import '../../domain/models/goal.dart';
import '../../domain/models/movement.dart';

abstract class Repository<T extends Entity> {
  // Emite la lista completa cada vez que cambia, incluidas las escrituras locales aún sin confirmar.
  Stream<List<T>> watch();

  // Lee del servidor; null si no hay conexión. Sirve para decidir si hace falta sembrar datos iniciales.
  Future<List<T>?> fetchRemote();

  // El id del borrador se ignora: lo asigna el repositorio.
  Future<T> add(T draft);

  Future<void> update(T item);

  Future<void> remove(String id);
}

class Repositories {
  const Repositories({
    required this.movements,
    required this.accounts,
    required this.categories,
    required this.budgets,
    required this.recurring,
    required this.debts,
    required this.goals,
  });

  final Repository<Movement> movements;
  final Repository<Account> accounts;
  final Repository<Category> categories;
  final Repository<Budget> budgets;
  // La app móvil aún no tiene gastos fijos, pero la web guarda en ellos el id de la cuenta y hay que mantenerlo al borrarla.
  final Repository<RawDoc> recurring;
  final Repository<Debt> debts;
  final Repository<Goal> goals;
}
