import 'entity.dart';

class SpaceMember {
  const SpaceMember({required this.name, required this.email});

  final String name;
  final String email;

  static SpaceMember fromMap(Map<String, Object?> data) =>
      SpaceMember(name: (data['name'] as String?) ?? '', email: (data['email'] as String?) ?? '');

  Map<String, Object?> toMap() => {'name': name, 'email': email};
}

// `ongoing`: gastos del día a día que se ven mes a mes. `project`: un viaje o evento con un único reparto.
enum SpaceKind {
  ongoing,
  project;

  // Los espacios anteriores al campo `kind` se tratan como proyecto, igual que en la web.
  static SpaceKind parse(Object? value) => value == 'ongoing' ? ongoing : project;
}

// Colección `spaces/{id}`: compartida entre miembros, no cuelga de `users`.
class Space implements Entity {
  const Space({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.memberIds,
    required this.members,
    this.invitedEmails = const [],
    this.skin,
    this.icon,
    this.kind = SpaceKind.project,
  });

  @override
  final String id;
  final String name;
  final String ownerId;
  final List<String> memberIds;
  final Map<String, SpaceMember> members;
  // Correos en minúsculas pendientes de aceptar.
  final List<String> invitedEmails;
  final String? skin;
  final String? icon;
  final SpaceKind kind;

  // Un miembro que salió conserva su ficha en `members`, así que el nombre se busca ahí aunque ya no esté en `memberIds`.
  String nameOf(String userId) {
    final member = members[userId];
    if (member == null) return 'Alguien';
    return member.name.isNotEmpty ? member.name : member.email;
  }

  static const codec = DocCodec<Space>(fromMap: _from, toMap: _to);

  static Space _from(String id, Map<String, Object?> data) {
    final rawMembers = data['members'];
    return Space(
      id: id,
      name: (data['name'] as String?) ?? 'Espacio',
      ownerId: (data['ownerId'] as String?) ?? '',
      memberIds: [...?(data['memberIds'] as List?)?.whereType<String>()],
      members: {
        if (rawMembers is Map)
          for (final entry in rawMembers.entries)
            if (entry.value is Map) entry.key as String: SpaceMember.fromMap(Map<String, Object?>.from(entry.value as Map)),
      },
      invitedEmails: [...?(data['invitedEmails'] as List?)?.whereType<String>()],
      skin: readString(data['skin']),
      icon: readString(data['icon']),
      kind: SpaceKind.parse(data['kind']),
    );
  }

  static Map<String, Object?> _to(Space s) => withoutNulls({
    'name': s.name,
    'ownerId': s.ownerId,
    'memberIds': s.memberIds,
    'members': {for (final e in s.members.entries) e.key: e.value.toMap()},
    'invitedEmails': s.invitedEmails,
    'skin': s.skin,
    'icon': s.icon,
    'kind': s.kind.name,
  });

  Space copyWith({
    String? ownerId,
    List<String>? memberIds,
    Map<String, SpaceMember>? members,
    List<String>? invitedEmails,
    String? skin,
    String? icon,
    SpaceKind? kind,
  }) => Space(
    id: id,
    name: name,
    ownerId: ownerId ?? this.ownerId,
    memberIds: memberIds ?? this.memberIds,
    members: members ?? this.members,
    invitedEmails: invitedEmails ?? this.invitedEmails,
    skin: skin ?? this.skin,
    icon: icon ?? this.icon,
    kind: kind ?? this.kind,
  );
}

enum ExpenseStatus {
  pending,
  paid,
  settled;

  static ExpenseStatus parse(Object? value) => ExpenseStatus.values.firstWhere((s) => s.name == value, orElse: () => ExpenseStatus.pending);
}

// `proposed`: lo registró quien paga y falta que lo acepte quien recibe.
enum PaymentState {
  proposed,
  accepted,
  rejected;

  static PaymentState parse(Object? value) => PaymentState.values.firstWhere((s) => s.name == value, orElse: () => PaymentState.proposed);
}

// Pago entre miembros para saldar deudas: lo paga `paidBy` del gasto y lo recibe `to`.
class SharedPayment {
  const SharedPayment({required this.to, required this.state});

  final String to;
  final PaymentState state;
}

// Subcolección `spaces/{id}/expenses`.
class SharedExpense implements Entity {
  const SharedExpense({
    required this.id,
    required this.description,
    required this.amountCents,
    required this.paidBy,
    required this.date,
    required this.split,
    this.status = ExpenseStatus.pending,
    this.notes,
    this.payment,
  });

  @override
  final String id;
  final String description;
  final int amountCents;
  final String paidBy;
  final String date;
  // Lo que corresponde a cada miembro; suma exactamente `amountCents`.
  final Map<String, int> split;
  final ExpenseStatus status;
  final String? notes;
  final SharedPayment? payment;

  static const codec = DocCodec<SharedExpense>(fromMap: _from, toMap: _to);

  static SharedExpense _from(String id, Map<String, Object?> data) {
    final rawSplit = data['split'];
    final rawPayment = data['payment'];
    return SharedExpense(
      id: id,
      description: (data['description'] as String?) ?? '',
      amountCents: readInt(data['amountCents']),
      paidBy: (data['paidBy'] as String?) ?? '',
      date: (data['date'] as String?) ?? '',
      split: {
        if (rawSplit is Map)
          for (final entry in rawSplit.entries) entry.key as String: readInt(entry.value),
      },
      status: ExpenseStatus.parse(data['status']),
      notes: readString(data['notes']),
      payment: rawPayment is Map
          ? SharedPayment(to: (rawPayment['to'] as String?) ?? '', state: PaymentState.parse(rawPayment['state']))
          : null,
    );
  }

  static Map<String, Object?> _to(SharedExpense e) => withoutNulls({
    'description': e.description,
    'amountCents': e.amountCents,
    'paidBy': e.paidBy,
    'date': e.date,
    'split': e.split,
    'status': e.status.name,
    'notes': e.notes,
    'payment': e.payment == null ? null : {'to': e.payment!.to, 'state': e.payment!.state.name},
  });

  SharedExpense copyWith({ExpenseStatus? status, SharedPayment? payment}) => SharedExpense(
    id: id,
    description: description,
    amountCents: amountCents,
    paidBy: paidBy,
    date: date,
    split: split,
    status: status ?? this.status,
    notes: notes,
    payment: payment ?? this.payment,
  );
}
