import 'entity.dart';
import 'movement.dart';

// Colección `users/{uid}/categories`.
class Category implements Entity {
  const Category({
    required this.id,
    required this.name,
    required this.type,
    required this.color,
    this.icon,
  });

  @override
  final String id;
  final String name;
  final MovementType type;
  // Índice en la paleta de categorías (0 a 7).
  final int color;
  final String? icon;

  static const codec = DocCodec<Category>(fromMap: _fromMap, toMap: _toMap);

  factory Category.fromMap(String id, Map<String, Object?> data) => Category(
        id: id,
        name: (data['name'] as String?) ?? 'Sin nombre',
        type: MovementType.parse(data['type']),
        color: readInt(data['color']),
        icon: readString(data['icon']),
      );

  static Category _fromMap(String id, Map<String, Object?> data) => Category.fromMap(id, data);

  static Map<String, Object?> _toMap(Category c) => c.toMap();

  Map<String, Object?> toMap() => withoutNulls({
        'name': name,
        'type': type.name,
        'color': color,
        'icon': icon,
      });

  Category copyWith({String? name, int? color, String? Function()? icon}) => Category(
        id: id,
        name: name ?? this.name,
        type: type,
        color: color ?? this.color,
        icon: icon != null ? icon() : this.icon,
      );
}

const defaultCategories = <Category>[
  Category(id: '', name: 'Vivienda', type: MovementType.expense, color: 3),
  Category(id: '', name: 'Comida', type: MovementType.expense, color: 0),
  Category(id: '', name: 'Transporte', type: MovementType.expense, color: 1),
  Category(id: '', name: 'Ocio', type: MovementType.expense, color: 2),
  Category(id: '', name: 'Salud', type: MovementType.expense, color: 6),
  Category(id: '', name: 'Suscripciones', type: MovementType.expense, color: 5),
  Category(id: '', name: 'Otros', type: MovementType.expense, color: 4),
  Category(id: '', name: 'Nómina', type: MovementType.income, color: 0),
  Category(id: '', name: 'Otros ingresos', type: MovementType.income, color: 1),
];
