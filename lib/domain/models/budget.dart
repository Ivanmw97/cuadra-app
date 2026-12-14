import 'entity.dart';

// Colección `users/{uid}/budgets`: un límite mensual por categoría, que se repite cada mes.
class Budget implements Entity {
  const Budget({required this.id, required this.categoryId, required this.limitCents});

  @override
  final String id;
  final String categoryId;
  final int limitCents;

  static const codec = DocCodec<Budget>(fromMap: _fromMap, toMap: _toMap);

  factory Budget.fromMap(String id, Map<String, Object?> data) => Budget(
        id: id,
        categoryId: (data['categoryId'] as String?) ?? '',
        limitCents: readInt(data['limitCents']),
      );

  static Budget _fromMap(String id, Map<String, Object?> data) => Budget.fromMap(id, data);

  static Map<String, Object?> _toMap(Budget b) => {'categoryId': b.categoryId, 'limitCents': b.limitCents};

  Budget copyWith({int? limitCents}) => Budget(id: id, categoryId: categoryId, limitCents: limitCents ?? this.limitCents);
}
