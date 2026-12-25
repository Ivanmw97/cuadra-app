const _months = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];
const _shortMonths = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sept', 'oct', 'nov', 'dic'];

String _pad(int n) => n.toString().padLeft(2, '0');

// Las fechas de la app son locales y se guardan como AAAA-MM-DD; toIso8601String cambiaría el día cerca de medianoche.
String toDateKey(DateTime date) => '${date.year}-${_pad(date.month)}-${_pad(date.day)}';

DateTime fromDateKey(String key) {
  final parts = key.split('-').map(int.parse).toList();
  return DateTime(parts[0], parts[1], parts[2]);
}

String today([DateTime? now]) => toDateKey(now ?? DateTime.now());

String currentMonth([DateTime? now]) => today(now).substring(0, 7);

String monthOf(String dateKey) => dateKey.substring(0, 7);

(int, int) _yearMonth(String month) {
  final parts = month.split('-');
  return (int.parse(parts[0]), int.parse(parts[1]));
}

String shiftMonth(String month, int delta) {
  final (year, m) = _yearMonth(month);
  final date = DateTime(year, m + delta, 1);
  return '${date.year}-${_pad(date.month)}';
}

int daysInMonth(String month) {
  final (year, m) = _yearMonth(month);
  return DateTime(year, m + 1, 0).day;
}

String addDays(String dateKey, int days) {
  final date = fromDateKey(dateKey);
  return toDateKey(DateTime(date.year, date.month, date.day + days));
}

String monthName(String month) => _months[_yearMonth(month).$2 - 1];

String monthLabel(String month) {
  final name = monthName(month);
  return '${name[0].toUpperCase()}${name.substring(1)} ${_yearMonth(month).$1}';
}

String shortMonthName(String month) => _shortMonths[_yearMonth(month).$2 - 1];

String shortDate(String dateKey) {
  final date = fromDateKey(dateKey);
  return '${_pad(date.day)} ${_shortMonths[date.month - 1]}';
}

String longDate(String dateKey) {
  final date = fromDateKey(dateKey);
  return '${date.day} de ${_months[date.month - 1]} de ${date.year}';
}

const _weekdays = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];

// Encabezado de un día en las listas: Hoy, Ayer o "Lunes 21".
String dayLabel(String dateKey, [DateTime? now]) {
  final todayKey = today(now);
  if (dateKey == todayKey) return 'Hoy';
  if (dateKey == addDays(todayKey, -1)) return 'Ayer';
  final date = fromDateKey(dateKey);
  return '${_weekdays[date.weekday - 1]} ${date.day}';
}
