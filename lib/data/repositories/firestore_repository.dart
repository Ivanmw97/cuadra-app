import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/account.dart';
import '../../domain/models/budget.dart';
import '../../domain/models/category.dart';
import '../../domain/models/debt.dart';
import '../../domain/models/entity.dart';
import '../../domain/models/goal.dart';
import '../../domain/models/movement.dart';
import 'repository.dart';

class FirestoreRepository<T extends Entity> implements Repository<T> {
  FirestoreRepository(this._collection, this._codec);

  final CollectionReference<Map<String, dynamic>> _collection;
  final DocCodec<T> _codec;

  List<T> _decode(QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs.map((doc) => _codec.fromMap(doc.id, doc.data())).toList();

  @override
  Stream<List<T>> watch() => _collection.snapshots().map(_decode);

  @override
  Future<List<T>?> fetchRemote() async {
    try {
      final snapshot = await _collection.get(const GetOptions(source: Source.server)).timeout(const Duration(seconds: 10));
      return _decode(snapshot);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<T> add(T draft) async {
    final ref = _collection.doc();
    final data = _codec.toMap(draft);
    await _settle(ref.set(data));
    return _codec.fromMap(ref.id, data);
  }

  @override
  Future<void> update(T item) => _settle(_collection.doc(item.id).set(_codec.toMap(item)));

  @override
  Future<void> remove(String id) => _settle(_collection.doc(id).delete());

  // Sin conexión la escritura queda en la cola local y su futuro no termina hasta sincronizar: la pantalla no debe quedarse esperando.
  Future<void> _settle(Future<void> write) => write.timeout(const Duration(seconds: 6), onTimeout: () {});
}

Repositories firestoreRepositories(String userId, [FirebaseFirestore? firestore]) {
  final db = firestore ?? FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> col(String name) => db.collection('users').doc(userId).collection(name);

  return Repositories(
    movements: FirestoreRepository(col('transactions'), Movement.codec),
    accounts: FirestoreRepository(col('accounts'), Account.codec),
    categories: FirestoreRepository(col('categories'), Category.codec),
    budgets: FirestoreRepository(col('budgets'), Budget.codec),
    recurring: FirestoreRepository(col('recurring'), RawDoc.codec),
    debts: FirestoreRepository(col('debts'), Debt.codec),
    goals: FirestoreRepository(col('goals'), Goal.codec),
  );
}
