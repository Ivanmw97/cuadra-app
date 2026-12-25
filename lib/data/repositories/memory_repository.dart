import 'dart:async';

import '../../domain/models/account.dart';
import '../../domain/models/budget.dart';
import '../../domain/models/category.dart';
import '../../domain/models/debt.dart';
import '../../domain/models/entity.dart';
import '../../domain/models/goal.dart';
import '../../domain/models/movement.dart';
import 'repository.dart';

// Repositorio en memoria para los tests: nada llama a Firebase.
class MemoryRepository<T extends Entity> implements Repository<T> {
  MemoryRepository(this._codec, [List<T> initial = const []]) : _items = List<T>.of(initial);

  final DocCodec<T> _codec;
  List<T> _items;
  int _next = 1;
  final _changes = StreamController<List<T>>.broadcast(sync: true);

  List<T> get items => List<T>.unmodifiable(_items);

  void _emit() => _changes.add(List<T>.of(_items));

  @override
  Stream<List<T>> watch() async* {
    yield List<T>.of(_items);
    yield* _changes.stream;
  }

  @override
  Future<List<T>?> fetchRemote() async => List<T>.of(_items);

  @override
  Future<T> add(T draft) async {
    // Pasa por el codec como en Firestore para que los tests detecten campos que se pierden al guardar.
    final created = _codec.fromMap('mem-${_next++}', _codec.toMap(draft));
    _items = [..._items, created];
    _emit();
    return created;
  }

  @override
  Future<void> update(T item) async {
    final stored = _codec.fromMap(item.id, _codec.toMap(item));
    _items = [for (final current in _items) current.id == item.id ? stored : current];
    _emit();
  }

  @override
  Future<void> remove(String id) async {
    _items = _items.where((item) => item.id != id).toList();
    _emit();
  }
}

Repositories memoryRepositories({
  List<Movement> movements = const [],
  List<Account> accounts = const [],
  List<Category> categories = const [],
  List<Budget> budgets = const [],
  List<Debt> debts = const [],
  List<Goal> goals = const [],
}) => Repositories(
  movements: MemoryRepository(Movement.codec, movements),
  accounts: MemoryRepository(Account.codec, accounts),
  categories: MemoryRepository(Category.codec, categories),
  budgets: MemoryRepository(Budget.codec, budgets),
  recurring: MemoryRepository(RawDoc.codec),
  debts: MemoryRepository(Debt.codec, debts),
  goals: MemoryRepository(Goal.codec, goals),
);
