import 'entity.dart';

// Colección `users/{uid}/goals`: metas de ahorro.
class Goal implements Entity {
  const Goal({
    required this.id,
    required this.name,
    required this.targetCents,
    required this.savedCents,
    this.color = 0,
    this.monthlyCents,
    this.contribDay,
    this.closedThrough,
    this.skin,
    this.icon,
  });

  @override
  final String id;
  final String name;
  final int targetCents;
  final int savedCents;
  final int color;
  final int? monthlyCents;
  final int? contribDay;
  final String? closedThrough;
  final String? skin;
  final String? icon;

  double get percent => targetCents > 0 ? (savedCents / targetCents * 100).clamp(0, 100).toDouble() : 0;

  bool get reached => savedCents >= targetCents;

  static const codec = DocCodec<Goal>(fromMap: _from, toMap: _to);

  static Goal _from(String id, Map<String, Object?> data) => Goal(
    id: id,
    name: (data['name'] as String?) ?? 'Meta',
    targetCents: readInt(data['targetCents']),
    savedCents: readInt(data['savedCents']),
    color: readInt(data['color']),
    monthlyCents: data['monthlyCents'] == null ? null : readInt(data['monthlyCents']),
    contribDay: data['contribDay'] == null ? null : readInt(data['contribDay']),
    closedThrough: readString(data['closedThrough']),
    skin: readString(data['skin']),
    icon: readString(data['icon']),
  );

  static Map<String, Object?> _to(Goal g) => withoutNulls({
    'name': g.name,
    'targetCents': g.targetCents,
    'savedCents': g.savedCents,
    'color': g.color,
    'monthlyCents': g.monthlyCents,
    'contribDay': g.contribDay,
    'closedThrough': g.closedThrough,
    'skin': g.skin,
    'icon': g.icon,
  });

  Goal copyWith({int? savedCents}) => Goal(
    id: id,
    name: name,
    targetCents: targetCents,
    savedCents: savedCents ?? this.savedCents,
    color: color,
    monthlyCents: monthlyCents,
    contribDay: contribDay,
    closedThrough: closedThrough,
    skin: skin,
    icon: icon,
  );
}
