import 'dart:async';

import '../../domain/models/space.dart';

class SpaceLook {
  const SpaceLook({this.skin, this.icon, this.kind = SpaceKind.project});

  final String? skin;
  final String? icon;
  final SpaceKind kind;
}

// Los espacios son compartidos (colección raíz `spaces`), así que se consultan por miembro o por correo invitado, no por usuario.
abstract class SpacesRepository {
  Stream<List<Space>> watchMine(String userId);

  Stream<List<Space>> watchInvites(String email);

  Stream<List<SharedExpense>> watchExpenses(String spaceId);

  Future<Space> create({required String name, required String ownerId, required SpaceMember owner, required SpaceLook look});

  Future<void> setLook(String spaceId, SpaceLook look);

  Future<void> leave(Space space, String userId);

  // Borra también los gastos: Firestore no elimina las subcolecciones al borrar el documento.
  Future<void> remove(String spaceId);

  Future<void> invite(String spaceId, String email);

  Future<void> cancelInvite(String spaceId, String email);

  Future<void> accept(String spaceId, String userId, SpaceMember member);

  Future<void> decline(String spaceId, String email);

  Future<SharedExpense> addExpense(String spaceId, SharedExpense draft);

  Future<void> updateExpense(String spaceId, SharedExpense expense);

  Future<void> removeExpense(String spaceId, String id);
}

// Implementación en memoria para los tests y la versión de demostración: nada llama a Firebase.
class MemorySpacesRepository implements SpacesRepository {
  MemorySpacesRepository({List<Space> spaces = const [], Map<String, List<SharedExpense>> expenses = const {}})
    : _spaces = List<Space>.of(spaces),
      _expenses = {for (final e in expenses.entries) e.key: List<SharedExpense>.of(e.value)};

  List<Space> _spaces;
  final Map<String, List<SharedExpense>> _expenses;
  int _next = 1;
  final _changes = StreamController<void>.broadcast(sync: true);

  List<Space> get spaces => List<Space>.unmodifiable(_spaces);

  List<SharedExpense> expensesOf(String spaceId) => List<SharedExpense>.unmodifiable(_expenses[spaceId] ?? const []);

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    await for (final _ in _changes.stream) {
      yield read();
    }
  }

  void _replace(String spaceId, Space Function(Space) change) {
    _spaces = [for (final s in _spaces) s.id == spaceId ? change(s) : s];
    _changes.add(null);
  }

  @override
  Stream<List<Space>> watchMine(String userId) => _watch(() => _spaces.where((s) => s.memberIds.contains(userId)).toList());

  @override
  Stream<List<Space>> watchInvites(String email) {
    final clean = email.toLowerCase();
    return _watch(() => _spaces.where((s) => s.invitedEmails.contains(clean)).toList());
  }

  @override
  Stream<List<SharedExpense>> watchExpenses(String spaceId) => _watch(() => List<SharedExpense>.of(_expenses[spaceId] ?? const []));

  @override
  Future<Space> create({required String name, required String ownerId, required SpaceMember owner, required SpaceLook look}) async {
    final draft = Space(
      id: 'space-${_next++}',
      name: name,
      ownerId: ownerId,
      memberIds: [ownerId],
      members: {ownerId: owner},
      skin: look.skin,
      icon: look.icon,
      kind: look.kind,
    );
    // Pasa por el codec como en Firestore para detectar campos que se pierdan al guardar.
    final created = Space.codec.fromMap(draft.id, Space.codec.toMap(draft));
    _spaces = [..._spaces, created];
    _changes.add(null);
    return created;
  }

  @override
  Future<void> setLook(String spaceId, SpaceLook look) async =>
      _replace(spaceId, (s) => s.copyWith(skin: look.skin, icon: look.icon, kind: look.kind));

  @override
  Future<void> leave(Space space, String userId) async {
    final rest = space.memberIds.where((id) => id != userId).toList();
    _replace(space.id, (s) => s.copyWith(memberIds: rest, ownerId: s.ownerId == userId && rest.isNotEmpty ? rest.first : s.ownerId));
  }

  @override
  Future<void> remove(String spaceId) async {
    _expenses.remove(spaceId);
    _spaces = _spaces.where((s) => s.id != spaceId).toList();
    _changes.add(null);
  }

  @override
  Future<void> invite(String spaceId, String email) async {
    final clean = email.toLowerCase();
    _replace(spaceId, (s) => s.invitedEmails.contains(clean) ? s : s.copyWith(invitedEmails: [...s.invitedEmails, clean]));
  }

  @override
  Future<void> cancelInvite(String spaceId, String email) async {
    final clean = email.toLowerCase();
    _replace(spaceId, (s) => s.copyWith(invitedEmails: s.invitedEmails.where((e) => e != clean).toList()));
  }

  @override
  Future<void> accept(String spaceId, String userId, SpaceMember member) async {
    final clean = member.email.toLowerCase();
    _replace(
      spaceId,
      (s) => s.copyWith(
        memberIds: s.memberIds.contains(userId) ? s.memberIds : [...s.memberIds, userId],
        members: {...s.members, userId: member},
        invitedEmails: s.invitedEmails.where((e) => e != clean).toList(),
      ),
    );
  }

  @override
  Future<void> decline(String spaceId, String email) => cancelInvite(spaceId, email);

  @override
  Future<SharedExpense> addExpense(String spaceId, SharedExpense draft) async {
    final created = SharedExpense.codec.fromMap('expense-${_next++}', SharedExpense.codec.toMap(draft));
    _expenses[spaceId] = [...?_expenses[spaceId], created];
    _changes.add(null);
    return created;
  }

  @override
  Future<void> updateExpense(String spaceId, SharedExpense expense) async {
    final stored = SharedExpense.codec.fromMap(expense.id, SharedExpense.codec.toMap(expense));
    _expenses[spaceId] = [for (final e in _expenses[spaceId] ?? const <SharedExpense>[]) e.id == expense.id ? stored : e];
    _changes.add(null);
  }

  @override
  Future<void> removeExpense(String spaceId, String id) async {
    _expenses[spaceId] = (_expenses[spaceId] ?? const <SharedExpense>[]).where((e) => e.id != id).toList();
    _changes.add(null);
  }
}
