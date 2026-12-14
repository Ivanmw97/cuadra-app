import 'package:cuadra/domain/models/account.dart';
import 'package:cuadra/domain/models/category.dart';
import 'package:cuadra/domain/models/movement.dart';

Movement movement({
  String id = 'm',
  MovementType type = MovementType.expense,
  int cents = 1000,
  String date = '2026-12-10',
  String categoryId = 'c1',
  String? accountId,
  String? cardId,
  String? statementOf,
  String? transferId,
  String? loanOf,
}) =>
    Movement(
      id: id,
      type: type,
      description: 'test',
      categoryId: categoryId,
      amountCents: cents,
      date: date,
      accountId: accountId,
      cardId: cardId,
      statementOf: statementOf,
      transferId: transferId,
      loanOf: loanOf,
    );

Account account({String id = 'a1', String name = 'Cuenta', int initial = 0, bool main = false, bool archived = false}) => Account(
      id: id,
      name: name,
      kind: AccountKind.checking,
      initialCents: initial,
      color: 0,
      main: main,
      archived: archived,
    );

Category category({String id = 'c1', String name = 'Comida', MovementType type = MovementType.expense}) =>
    Category(id: id, name: name, type: type, color: 0);
