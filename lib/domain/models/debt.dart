import 'entity.dart';

enum DebtKind {
  card('Tarjeta de crédito'),
  loan('Préstamo'),
  other('Otra deuda');

  const DebtKind(this.label);

  final String label;

  static DebtKind parse(Object? value) => DebtKind.values.firstWhere((k) => k.name == value, orElse: () => DebtKind.other);
}

// Una financiación de tarjeta: cuotas iguales desde `startMonth`.
class FinancingPlan {
  const FinancingPlan({
    required this.id,
    required this.name,
    required this.totalCents,
    required this.months,
    required this.startMonth,
    this.source,
  });

  final String id;
  final String name;
  final int totalCents;
  final int months;
  final String startMonth;
  // Mes (AAAA-MM) de los gastos que se financiaron con este plan.
  final String? source;

  factory FinancingPlan.fromMap(Map<String, Object?> data) => FinancingPlan(
    id: (data['id'] as String?) ?? '',
    name: (data['name'] as String?) ?? '',
    totalCents: readInt(data['totalCents']),
    months: readInt(data['months'], 1),
    startMonth: (data['startMonth'] as String?) ?? '1970-01',
    source: readString(data['source']),
  );

  Map<String, Object?> toMap() =>
      withoutNulls({'id': id, 'name': name, 'totalCents': totalCents, 'months': months, 'startMonth': startMonth, 'source': source});
}

// Colección `users/{uid}/debts`. Se guarda sobre el documento original para no perder campos que solo conoce la web.
class Debt implements Entity {
  const Debt({
    required this.id,
    required this.name,
    required this.kind,
    required this.balanceCents,
    this.limitCents = 0,
    this.aprPercent = 0,
    this.minPaymentCents = 0,
    this.dueDay = 0,
    this.plans,
    this.closedThrough,
    this.skin,
    this.icon,
    this.lender,
    this.accountId,
    this.extra = const {},
  });

  @override
  final String id;
  final String name;
  final DebtKind kind;
  final int balanceCents;
  final int limitCents;
  final double aprPercent;
  final int minPaymentCents;
  final int dueDay;
  final List<FinancingPlan>? plans;
  final String? closedThrough;
  final String? skin;
  final String? icon;
  final String? lender;
  final String? accountId;
  final Map<String, Object?> extra;

  bool get isCard => kind == DebtKind.card;

  static const _known = {
    'name',
    'kind',
    'balanceCents',
    'limitCents',
    'aprPercent',
    'minPaymentCents',
    'dueDay',
    'plans',
    'closedThrough',
    'skin',
    'icon',
    'lender',
    'accountId',
  };

  static const codec = DocCodec<Debt>(fromMap: _from, toMap: _to);

  static Debt _from(String id, Map<String, Object?> data) => Debt.fromMap(id, data);

  static Map<String, Object?> _to(Debt debt) => debt.toMap();

  factory Debt.fromMap(String id, Map<String, Object?> data) {
    final rawPlans = data['plans'];
    return Debt(
      id: id,
      name: (data['name'] as String?) ?? 'Deuda',
      kind: DebtKind.parse(data['kind']),
      balanceCents: readInt(data['balanceCents']),
      limitCents: readInt(data['limitCents']),
      aprPercent: data['aprPercent'] is num ? (data['aprPercent'] as num).toDouble() : 0,
      minPaymentCents: readInt(data['minPaymentCents']),
      dueDay: readInt(data['dueDay']),
      plans: rawPlans is List
          ? [
              for (final p in rawPlans)
                if (p is Map) FinancingPlan.fromMap(Map<String, Object?>.from(p)),
            ]
          : null,
      closedThrough: readString(data['closedThrough']),
      skin: readString(data['skin']),
      icon: readString(data['icon']),
      lender: readString(data['lender']),
      accountId: readString(data['accountId']),
      extra: {
        for (final e in data.entries)
          if (!_known.contains(e.key)) e.key: e.value,
      },
    );
  }

  Map<String, Object?> toMap() => {
    ...extra,
    ...withoutNulls({
      'name': name,
      'kind': kind.name,
      'balanceCents': balanceCents,
      'limitCents': limitCents,
      'aprPercent': aprPercent,
      'minPaymentCents': minPaymentCents,
      'dueDay': dueDay,
      'plans': plans?.map((p) => p.toMap()).toList(),
      'closedThrough': closedThrough,
      'skin': skin,
      'icon': icon,
      'lender': lender,
      'accountId': accountId,
    }),
  };

  Debt copyWith({int? balanceCents, List<FinancingPlan>? plans, String? closedThrough}) => Debt(
    id: id,
    name: name,
    kind: kind,
    balanceCents: balanceCents ?? this.balanceCents,
    limitCents: limitCents,
    aprPercent: aprPercent,
    minPaymentCents: minPaymentCents,
    dueDay: dueDay,
    plans: plans ?? this.plans,
    closedThrough: closedThrough ?? this.closedThrough,
    skin: skin,
    icon: icon,
    lender: lender,
    accountId: accountId,
    extra: extra,
  );
}
