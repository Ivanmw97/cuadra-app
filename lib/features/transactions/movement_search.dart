import '../../core/format/money.dart';
import '../../domain/models/account.dart';
import '../../domain/models/category.dart';
import '../../domain/models/movement.dart';

const _accents = {
  'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', 'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e', 'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i', //
  'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o', 'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u', 'ñ': 'n', 'ç': 'c',
};

// Minúsculas y sin tildes, carácter a carácter: el resultado mide lo mismo que el original, así que las posiciones de una
// coincidencia sirven para resaltar el texto original.
String normalizeSearch(String text) {
  final lower = text.toLowerCase();
  final out = StringBuffer();
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    out.write(_accents[char] ?? char);
  }
  return out.toString();
}

// El importe se admite con coma o con punto ("12,5" y "12.5").
String _normalizeQuery(String query) => normalizeSearch(query.trim()).replaceAll('.', ',');

// Busca en el detalle, la categoría, la cuenta y el importe.
bool matchesSearch(Movement m, String query, {required List<Category> categories, required List<Account> accounts, String? accountName}) {
  final q = _normalizeQuery(query);
  if (q.isEmpty) return true;
  final category = categories.where((c) => c.id == m.categoryId).firstOrNull?.name ?? '';
  final haystack = [
    normalizeSearch(m.description),
    normalizeSearch(category),
    normalizeSearch(accountName ?? ''),
    moneyInput(m.amountCents),
  ];
  return haystack.any((text) => text.contains(q));
}

// Posición de la coincidencia dentro del detalle, para resaltarla; null si no está ahí.
({int start, int end})? matchInDescription(String description, String query) {
  final q = normalizeSearch(query.trim());
  if (q.isEmpty) return null;
  final at = normalizeSearch(description).indexOf(q);
  return at < 0 ? null : (start: at, end: at + q.length);
}
