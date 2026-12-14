import 'package:cuadra/core/format/dates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('toDateKey y fromDateKey son inversas', () {
    expect(toDateKey(DateTime(2026, 3, 5)), '2026-03-05');
    expect(fromDateKey('2026-03-05'), DateTime(2026, 3, 5));
  });

  test('today y currentMonth usan la fecha local indicada', () {
    final now = DateTime(2026, 12, 31, 23, 59);
    expect(today(now), '2026-12-31');
    expect(currentMonth(now), '2026-12');
  });

  test('shiftMonth cruza años', () {
    expect(shiftMonth('2026-12', 1), '2027-01');
    expect(shiftMonth('2026-01', -1), '2025-12');
    expect(shiftMonth('2026-03', -14), '2025-01');
  });

  test('daysInMonth contempla bisiestos', () {
    expect(daysInMonth('2028-02'), 29);
    expect(daysInMonth('2026-02'), 28);
    expect(daysInMonth('2026-12'), 31);
  });

  test('addDays cambia de mes', () {
    expect(addDays('2026-12-31', 1), '2027-01-01');
    expect(addDays('2026-03-01', -1), '2026-02-28');
  });

  test('nombres en español', () {
    expect(monthName('2026-09'), 'septiembre');
    expect(shortMonthName('2026-09'), 'sept');
    expect(monthLabel('2026-12'), 'Diciembre 2026');
    expect(longDate('2026-12-09'), '9 de diciembre de 2026');
  });
}
