import 'package:cuadra/domain/models/account.dart';
import 'package:cuadra/domain/models/movement.dart';
import 'package:cuadra/domain/models/profile.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  test('Movement no escribe campos opcionales vacíos', () {
    final map = Movement.codec.toMap(movement());
    expect(map.containsKey('accountId'), isFalse);
    expect(map.containsKey('transferId'), isFalse);
    expect(map.values.contains(null), isFalse);
    expect(map['amountCents'], 1000);
    expect(map['type'], 'expense');
  });

  test('Movement sobrevive a ida y vuelta', () {
    final original = movement(accountId: 'a', cardId: 'k', transferId: 't');
    final back = Movement.codec.fromMap('id', Movement.codec.toMap(original));
    expect(back.accountId, 'a');
    expect(back.cardId, 'k');
    expect(back.transferId, 't');
    expect(back.amountCents, original.amountCents);
  });

  test('Movement tolera importes que llegan como double', () {
    final m = Movement.fromMap('x', {'type': 'income', 'amountCents': 1250.0, 'date': '2026-01-01'});
    expect(m.amountCents, 1250);
    expect(m.isIncome, isTrue);
  });

  test('Account sobrevive a ida y vuelta', () {
    final original = account(id: 'a', initial: 4200, main: true).copyWith(bank: () => 'ING', icon: () => 'banco');
    final back = Account.codec.fromMap('a', Account.codec.toMap(original));
    expect(back.initialCents, 4200);
    expect(back.main, isTrue);
    expect(back.bank, 'ING');
  });

  test('copyWith puede borrar el banco', () {
    final a = account().copyWith(bank: () => 'ING');
    expect(a.copyWith(bank: () => null).bank, isNull);
  });

  group('ProfileData', () {
    test('lee los campos snake_case de la web', () {
      final p = ProfileData.fromMap({'first_name': 'Iván', 'last_name': 'M', 'onboarded': true});
      expect(p.firstName, 'Iván');
      expect(p.onboarded, isTrue);
    });

    test('el alias manda sobre el nombre', () {
      expect(ProfileData.fromMap({'alias': 'Ivi', 'first_name': 'Iván'}).displayName(null), 'Ivi');
      expect(ProfileData.fromMap({'first_name': 'Iván', 'last_name': 'M'}).displayName(null), 'Iván M');
    });

    test('sin nombre usa el correo', () {
      expect(const ProfileData().displayName('ivan@example.com'), 'ivan');
      expect(const ProfileData().displayName(null), 'Usuario');
    });
  });
}
