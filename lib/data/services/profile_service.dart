import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/profile.dart';

abstract class ProfileService {
  Stream<ProfileData?> watch(String userId);

  // Fusiona solo los campos indicados: el resto del perfil (foto, avatar, tema) no se toca.
  Future<void> save(String userId, Map<String, Object?> patch);

  // Crea la ficha si no existe, sin pisar la que ya haya (por ejemplo la creada desde la web).
  Future<void> ensure(String userId, Map<String, Object?> defaults);
}

class FirestoreProfileService implements ProfileService {
  FirestoreProfileService([FirebaseFirestore? firestore]) : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String userId) => _db.collection('users').doc(userId);

  @override
  Stream<ProfileData?> watch(String userId) => _doc(userId).snapshots().map((snapshot) {
        final data = snapshot.data();
        return data == null ? null : ProfileData.fromMap(data);
      });

  @override
  Future<void> save(String userId, Map<String, Object?> patch) =>
      _doc(userId).set(patch, SetOptions(merge: true)).timeout(const Duration(seconds: 6), onTimeout: () {});

  @override
  Future<void> ensure(String userId, Map<String, Object?> defaults) async {
    final snapshot = await _doc(userId).get();
    if (!snapshot.exists) await save(userId, defaults);
  }
}
