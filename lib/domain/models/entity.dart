abstract interface class Entity {
  String get id;
}

// Convierte entre un documento de Firestore y su modelo; los repositorios no conocen los campos.
class DocCodec<T extends Entity> {
  const DocCodec({required this.fromMap, required this.toMap});

  final T Function(String id, Map<String, Object?> data) fromMap;
  final Map<String, Object?> Function(T item) toMap;
}

int readInt(Object? value, [int fallback = 0]) => value is num ? value.toInt() : fallback;

String? readString(Object? value) => value is String && value.isNotEmpty ? value : null;

// Firestore no admite campos nulos útiles: los opcionales se omiten en vez de escribirse como null.
Map<String, Object?> withoutNulls(Map<String, Object?> map) => {
      for (final entry in map.entries)
        if (entry.value != null) entry.key: entry.value,
    };

// Documento sin modelo propio (gastos fijos, deudas): solo se toca algún campo suelto y el resto se conserva tal cual.
class RawDoc implements Entity {
  const RawDoc(this.id, this.data);

  @override
  final String id;
  final Map<String, Object?> data;

  static const codec = DocCodec<RawDoc>(fromMap: _from, toMap: _to);

  static RawDoc _from(String id, Map<String, Object?> data) => RawDoc(id, Map<String, Object?>.of(data));

  static Map<String, Object?> _to(RawDoc doc) => Map<String, Object?>.of(doc.data);
}
