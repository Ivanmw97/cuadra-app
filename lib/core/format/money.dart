String _group(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

// Se formatea a mano: el agrupado de miles de intl cambia entre versiones y las cifras de 4 dígitos deben llevar punto.
String formatMoney(int cents) {
  final abs = cents.abs();
  final text = '${_group(abs ~/ 100)},${(abs % 100).toString().padLeft(2, '0')} €';
  return cents < 0 ? '-$text' : text;
}

// El menos tipográfico se lee mejor que el guion junto a cifras.
String formatSigned(int cents) {
  if (cents == 0) return formatMoney(0);
  return '${cents > 0 ? '+' : '−'}${formatMoney(cents.abs())}';
}

String formatCompact(double euros) {
  final abs = euros.abs();
  if (abs >= 1000) {
    final k = (euros / 1000).toStringAsFixed(abs >= 10000 ? 0 : 1).replaceAll('.', ',');
    return '${k.endsWith(',0') ? k.substring(0, k.length - 2) : k} k';
  }
  return euros.round().toString();
}

int? parseMoney(String text) {
  final cleaned = text.replaceAll(RegExp(r'[\s€]'), '');
  if (cleaned.isEmpty) return null;
  final normalized = cleaned.contains(',') ? cleaned.replaceAll('.', '').replaceFirst(',', '.') : cleaned;
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(normalized)) return null;
  return (double.parse(normalized) * 100).round();
}

// Como parseMoney, pero admite un saldo negativo.
int? parseSignedMoney(String text) {
  final trimmed = text.trim();
  final negative = trimmed.startsWith('-') || trimmed.startsWith('−');
  final value = parseMoney(negative ? trimmed.substring(1) : trimmed);
  if (value == null) return null;
  return negative ? -value : value;
}

String moneyInput(int cents) => (cents / 100).toStringAsFixed(2).replaceAll('.', ',');
