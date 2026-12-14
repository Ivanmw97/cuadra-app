import 'package:cuadra/core/format/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatMoney', () {
    test('agrupa miles con punto y usa coma decimal', () {
      expect(formatMoney(123456), '1.234,56\u00a0€');
      expect(formatMoney(5), '0,05\u00a0€');
      expect(formatMoney(100000000), '1.000.000,00\u00a0€');
    });

    test('los negativos llevan signo delante', () {
      expect(formatMoney(-2550), '-25,50\u00a0€');
    });
  });

  test('formatSigned usa el menos tipográfico', () {
    expect(formatSigned(1000), '+10,00\u00a0€');
    expect(formatSigned(-1000), '−10,00\u00a0€');
    expect(formatSigned(0), '0,00\u00a0€');
  });

  group('parseMoney', () {
    test('acepta coma y punto decimal', () {
      expect(parseMoney('12,5'), 1250);
      expect(parseMoney('12.50'), 1250);
      expect(parseMoney('1.234,56'), 123456);
      expect(parseMoney(' 7 € '), 700);
    });

    test('rechaza lo que no es un importe', () {
      expect(parseMoney(''), isNull);
      expect(parseMoney('abc'), isNull);
      expect(parseMoney('1,234'), isNull);
      expect(parseMoney('-5'), isNull);
    });
  });

  test('parseSignedMoney admite negativos', () {
    expect(parseSignedMoney('-12,50'), -1250);
    expect(parseSignedMoney('−3'), -300);
    expect(parseSignedMoney('4'), 400);
    expect(parseSignedMoney('x'), isNull);
  });

  test('moneyInput devuelve texto que parseMoney entiende', () {
    expect(parseMoney(moneyInput(123456)), 123456);
  });
}
