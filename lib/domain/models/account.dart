import 'entity.dart';

enum AccountKind {
  checking('Corriente'),
  cash('Efectivo'),
  savings('Ahorro'),
  other('Otra');

  const AccountKind(this.label);

  final String label;

  static AccountKind parse(Object? value) =>
      AccountKind.values.firstWhere((k) => k.name == value, orElse: () => AccountKind.other);
}

// Colección `users/{uid}/accounts`.
class Account implements Entity {
  const Account({
    required this.id,
    required this.name,
    required this.kind,
    required this.initialCents,
    required this.color,
    this.icon,
    this.bank,
    this.main = false,
    this.initialSet = false,
    this.archived = false,
  });

  @override
  final String id;
  final String name;
  final AccountKind kind;
  // El saldo actual es este más todos los movimientos de la cuenta.
  final int initialCents;
  // Índice en la paleta de categorías (0 a 7).
  final int color;
  final String? icon;
  final String? bank;
  // La cuenta donde caen los movimientos que no indican otra.
  final bool main;
  // Falso hasta que el usuario indica cuánto dinero tiene en la cuenta.
  final bool initialSet;
  final bool archived;

  String get defaultIcon => kind == AccountKind.cash ? 'dinero' : kind == AccountKind.savings ? 'hucha' : 'banco';

  static const codec = DocCodec<Account>(fromMap: _fromMap, toMap: _toMap);

  factory Account.fromMap(String id, Map<String, Object?> data) => Account(
        id: id,
        name: (data['name'] as String?) ?? 'Cuenta',
        kind: AccountKind.parse(data['kind']),
        initialCents: readInt(data['initialCents']),
        color: readInt(data['color']),
        icon: readString(data['icon']),
        bank: readString(data['bank']),
        main: data['main'] == true,
        initialSet: data['initialSet'] == true,
        archived: data['archived'] == true,
      );

  static Account _fromMap(String id, Map<String, Object?> data) => Account.fromMap(id, data);

  static Map<String, Object?> _toMap(Account a) => a.toMap();

  // Los booleanos falsos se omiten igual que en la web, donde los campos opcionales no existen.
  Map<String, Object?> toMap() => withoutNulls({
        'name': name,
        'kind': kind.name,
        'initialCents': initialCents,
        'color': color,
        'icon': icon,
        'bank': bank,
        'main': main ? true : null,
        'initialSet': initialSet ? true : null,
        'archived': archived ? true : null,
      });

  Account copyWith({
    String? name,
    AccountKind? kind,
    int? initialCents,
    int? color,
    String? Function()? icon,
    String? Function()? bank,
    bool? main,
    bool? initialSet,
    bool? archived,
  }) =>
      Account(
        id: id,
        name: name ?? this.name,
        kind: kind ?? this.kind,
        initialCents: initialCents ?? this.initialCents,
        color: color ?? this.color,
        icon: icon != null ? icon() : this.icon,
        bank: bank != null ? bank() : this.bank,
        main: main ?? this.main,
        initialSet: initialSet ?? this.initialSet,
        archived: archived ?? this.archived,
      );
}
