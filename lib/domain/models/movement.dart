import 'entity.dart';

enum MovementType {
  income,
  expense;

  static MovementType parse(Object? value) => value == 'income' ? income : expense;
}

// Colección `users/{uid}/transactions`. Se llama Movement para no chocar con Transaction de Firestore.
class Movement implements Entity {
  const Movement({
    required this.id,
    required this.type,
    required this.description,
    required this.categoryId,
    required this.amountCents,
    required this.date,
    this.accountId,
    this.recurringId,
    this.goalId,
    this.debtId,
    this.cardId,
    this.statementOf,
    this.transferId,
    this.loanOf,
    this.spaceId,
    this.spaceExpenseId,
  });

  @override
  final String id;
  final MovementType type;
  final String description;
  final String categoryId;
  final int amountCents;
  // AAAA-MM-DD
  final String date;
  // Sin cuenta se asume la principal.
  final String? accountId;
  final String? recurringId;
  final String? goalId;
  final String? debtId;
  // Gasto pagado con tarjeta: cuenta al comprar, pero el dinero sale de la cuenta cuando se cobra la tarjeta.
  final String? cardId;
  // Cargo mensual de una tarjeta: mueve dinero de la cuenta pero no es un gasto nuevo.
  final String? statementOf;
  // Las dos mitades de un traspaso comparten este id.
  final String? transferId;
  // Dinero de un préstamo que entra en la cuenta.
  final String? loanOf;
  final String? spaceId;
  final String? spaceExpenseId;

  bool get isIncome => type == MovementType.income;

  // Los movimientos enlazados a otras secciones solo se pueden borrar desde el móvil.
  bool get isLinked => transferId != null || loanOf != null || spaceId != null;

  static const codec = DocCodec<Movement>(fromMap: _fromMap, toMap: _toMap);

  factory Movement.fromMap(String id, Map<String, Object?> data) => Movement(
        id: id,
        type: MovementType.parse(data['type']),
        description: (data['description'] as String?) ?? '',
        categoryId: (data['categoryId'] as String?) ?? '',
        amountCents: readInt(data['amountCents']),
        date: (data['date'] as String?) ?? '1970-01-01',
        accountId: readString(data['accountId']),
        recurringId: readString(data['recurringId']),
        goalId: readString(data['goalId']),
        debtId: readString(data['debtId']),
        cardId: readString(data['cardId']),
        statementOf: readString(data['statementOf']),
        transferId: readString(data['transferId']),
        loanOf: readString(data['loanOf']),
        spaceId: readString(data['spaceId']),
        spaceExpenseId: readString(data['spaceExpenseId']),
      );

  static Movement _fromMap(String id, Map<String, Object?> data) => Movement.fromMap(id, data);

  static Map<String, Object?> _toMap(Movement m) => m.toMap();

  Map<String, Object?> toMap() => withoutNulls({
        'type': type.name,
        'description': description,
        'categoryId': categoryId,
        'amountCents': amountCents,
        'date': date,
        'accountId': accountId,
        'recurringId': recurringId,
        'goalId': goalId,
        'debtId': debtId,
        'cardId': cardId,
        'statementOf': statementOf,
        'transferId': transferId,
        'loanOf': loanOf,
        'spaceId': spaceId,
        'spaceExpenseId': spaceExpenseId,
      });

  // `accountId` se pasa como función para poder dejarlo vacío (null) a propósito.
  Movement copyWith({
    String? id,
    MovementType? type,
    String? description,
    String? categoryId,
    int? amountCents,
    String? date,
    String? Function()? accountId,
  }) =>
      Movement(
        id: id ?? this.id,
        type: type ?? this.type,
        description: description ?? this.description,
        categoryId: categoryId ?? this.categoryId,
        amountCents: amountCents ?? this.amountCents,
        date: date ?? this.date,
        accountId: accountId != null ? accountId() : this.accountId,
        recurringId: recurringId,
        goalId: goalId,
        debtId: debtId,
        cardId: cardId,
        statementOf: statementOf,
        transferId: transferId,
        loanOf: loanOf,
        spaceId: spaceId,
        spaceExpenseId: spaceExpenseId,
      );
}
