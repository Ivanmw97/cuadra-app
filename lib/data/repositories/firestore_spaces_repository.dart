import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/space.dart';
import 'spaces_repository.dart';

class FirestoreSpacesRepository implements SpacesRepository {
  FirestoreSpacesRepository([FirebaseFirestore? firestore]) : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _spaces => _db.collection('spaces');

  CollectionReference<Map<String, dynamic>> _expenses(String spaceId) => _spaces.doc(spaceId).collection('expenses');

  List<Space> _decodeSpaces(QuerySnapshot<Map<String, dynamic>> snapshot) =>
      snapshot.docs.map((doc) => Space.codec.fromMap(doc.id, doc.data())).toList();

  @override
  Stream<List<Space>> watchMine(String userId) => _spaces.where('memberIds', arrayContains: userId).snapshots().map(_decodeSpaces);

  @override
  Stream<List<Space>> watchInvites(String email) =>
      _spaces.where('invitedEmails', arrayContains: email.toLowerCase()).snapshots().map(_decodeSpaces);

  @override
  Stream<List<SharedExpense>> watchExpenses(String spaceId) =>
      _expenses(spaceId).snapshots().map((s) => s.docs.map((d) => SharedExpense.codec.fromMap(d.id, d.data())).toList());

  @override
  Future<Space> create({required String name, required String ownerId, required SpaceMember owner, required SpaceLook look}) async {
    final ref = _spaces.doc();
    final draft = Space(
      id: ref.id,
      name: name,
      ownerId: ownerId,
      memberIds: [ownerId],
      members: {ownerId: owner},
      skin: look.skin,
      icon: look.icon,
      kind: look.kind,
    );
    await _settle(ref.set(Space.codec.toMap(draft)));
    return draft;
  }

  Map<String, Object?> _look(SpaceLook look) => {
    'kind': look.kind.name,
    if (look.skin != null) 'skin': look.skin,
    if (look.icon != null) 'icon': look.icon,
  };

  @override
  Future<void> setLook(String spaceId, SpaceLook look) => _settle(_spaces.doc(spaceId).update(_look(look)));

  // Se conserva su ficha en `members` para que sus gastos antiguos sigan mostrando el nombre.
  @override
  Future<void> leave(Space space, String userId) {
    final rest = space.memberIds.where((id) => id != userId).toList();
    return _settle(
      _spaces.doc(space.id).update({
        'memberIds': FieldValue.arrayRemove([userId]),
        if (space.ownerId == userId && rest.isNotEmpty) 'ownerId': rest.first,
      }),
    );
  }

  @override
  Future<void> remove(String spaceId) async {
    final expenses = await _expenses(spaceId).get();
    await Future.wait(expenses.docs.map((d) => d.reference.delete()));
    await _spaces.doc(spaceId).delete();
  }

  @override
  Future<void> invite(String spaceId, String email) => _settle(
    _spaces.doc(spaceId).update({
      'invitedEmails': FieldValue.arrayUnion([email.toLowerCase()]),
    }),
  );

  @override
  Future<void> cancelInvite(String spaceId, String email) => _settle(
    _spaces.doc(spaceId).update({
      'invitedEmails': FieldValue.arrayRemove([email.toLowerCase()]),
    }),
  );

  @override
  Future<void> accept(String spaceId, String userId, SpaceMember member) => _settle(
    _spaces.doc(spaceId).update({
      'memberIds': FieldValue.arrayUnion([userId]),
      'members.$userId': member.toMap(),
      'invitedEmails': FieldValue.arrayRemove([member.email.toLowerCase()]),
    }),
  );

  @override
  Future<void> decline(String spaceId, String email) => cancelInvite(spaceId, email);

  @override
  Future<SharedExpense> addExpense(String spaceId, SharedExpense draft) async {
    final ref = _expenses(spaceId).doc();
    final data = SharedExpense.codec.toMap(draft);
    await _settle(ref.set(data));
    return SharedExpense.codec.fromMap(ref.id, data);
  }

  @override
  Future<void> updateExpense(String spaceId, SharedExpense expense) =>
      _settle(_expenses(spaceId).doc(expense.id).set(SharedExpense.codec.toMap(expense)));

  @override
  Future<void> removeExpense(String spaceId, String id) => _settle(_expenses(spaceId).doc(id).delete());

  // Sin conexión la escritura queda en la cola local y su futuro no termina hasta sincronizar.
  Future<void> _settle(Future<void> write) => write.timeout(const Duration(seconds: 6), onTimeout: () {});
}
