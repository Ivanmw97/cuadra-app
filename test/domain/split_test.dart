import 'package:cuadra/domain/logic/space_months.dart';
import 'package:cuadra/domain/logic/split.dart';
import 'package:cuadra/domain/models/space.dart';
import 'package:flutter_test/flutter_test.dart';

SharedExpense expense(
  String paidBy,
  int cents,
  Map<String, int> split, {
  ExpenseStatus status = ExpenseStatus.pending,
  String date = '2026-12-01',
  SharedPayment? payment,
}) => SharedExpense(
  id: '$paidBy-$cents',
  description: 'x',
  amountCents: cents,
  paidBy: paidBy,
  date: date,
  split: split,
  status: status,
  payment: payment,
);

void main() {
  group('reparto de gastos', () {
    test('reparte en partes iguales sin perder céntimos', () {
      final split = equalSplit(1000, ['a', 'b', 'c']);
      expect(split, {'a': 334, 'b': 333, 'c': 333});
      expect(splitTotal(split), 1000);
    });

    test('sin miembros no reparte nada', () {
      expect(equalSplit(1000, []), isEmpty);
    });

    test('el que paga acumula a favor y los demás deben su parte', () {
      final result = balances(
        [
          expense('a', 3000, equalSplit(3000, ['a', 'b', 'c'])),
        ],
        ['a', 'b', 'c'],
      );
      expect(result, {'a': 2000, 'b': -1000, 'c': -1000});
    });

    test('ignora gastos ya pagados o liquidados', () {
      final result = balances(
        [
          expense('a', 3000, {'a': 1500, 'b': 1500}, status: ExpenseStatus.paid),
          expense('a', 1000, {'a': 500, 'b': 500}, status: ExpenseStatus.settled),
        ],
        ['a', 'b'],
      );
      expect(result, {'a': 0, 'b': 0});
    });

    test('propone pocos pagos que dejan todo a cero', () {
      expect(settlements({'a': 3000, 'b': -1000, 'c': -2000}), const [
        Transfer(from: 'c', to: 'a', cents: 2000),
        Transfer(from: 'b', to: 'a', cents: 1000),
      ]);
    });

    test('con importes iguales respeta el orden de aparición', () {
      expect(settlements({'a': 1000, 'b': -500, 'c': -500}), const [
        Transfer(from: 'b', to: 'a', cents: 500),
        Transfer(from: 'c', to: 'a', cents: 500),
      ]);
    });

    test('sin deudas no propone nada', () {
      expect(settlements({'a': 0, 'b': 0}), isEmpty);
    });
  });

  group('espacios mes a mes', () {
    SharedExpense at(String id, String date, String paidBy, int cents, [ExpenseStatus status = ExpenseStatus.pending]) => SharedExpense(
      id: id,
      description: id,
      amountCents: cents,
      paidBy: paidBy,
      date: date,
      split: equalSplit(cents, ['a', 'b']),
      status: status,
    );

    final list = [
      at('luz-abr', '2026-04-10', 'a', 6000),
      at('agua-abr', '2026-04-12', 'b', 2000, ExpenseStatus.paid),
      at('luz-may', '2026-05-09', 'b', 4000),
    ];

    test('agrupa por mes, del más reciente al más antiguo', () {
      expect(monthSummaries(list, ['a', 'b']).map((m) => (m.month, m.count, m.totalCents)), [('2026-05', 1, 4000), ('2026-04', 2, 8000)]);
    });

    test('calcula quién debe a quién en cada mes con lo que sigue por pagar', () {
      final [may, april] = monthSummaries(list, ['a', 'b']);
      expect(may.transfers, const [Transfer(from: 'a', to: 'b', cents: 2000)]);
      expect(april.transfers, const [Transfer(from: 'b', to: 'a', cents: 3000)]);
      expect(april.settled, isFalse);
    });

    test('marca un mes como saldado cuando nada queda por pagar', () {
      expect(summarizeMonth([at('x', '2026-03-01', 'a', 1000, ExpenseStatus.paid)], '2026-03', ['a', 'b']).settled, isTrue);
    });

    test('resume por persona lo puesto y lo que le corresponde', () {
      final rows = personRows(list, ['a', 'b']);
      expect(rows.map((r) => (r.id, r.paidCents, r.shareCents, r.balanceCents)), [('a', 6000, 6000, 1000), ('b', 6000, 6000, -1000)]);
    });

    test('separa los gastos por año', () {
      SharedExpense e(String date) =>
          SharedExpense(id: date, description: 'x', amountCents: 100, paidBy: 'a', date: date, split: const {'a': 100});
      expect(expensesOfYear([e('2025-12-31'), e('2026-01-01')], 2026).map((x) => x.id), ['2026-01-01']);
    });
  });

  group('pagos entre miembros', () {
    SharedExpense payment(PaymentState state) => expense(
      'b',
      4000,
      const {'a': 4000},
      date: '2026-12-10',
      payment: SharedPayment(to: 'a', state: state),
    );
    final rent = expense('a', 8000, const {'a': 4000, 'b': 4000});

    test('un pago aceptado reduce lo que se debe; uno propuesto o rechazado no cuenta', () {
      expect(balances([rent, payment(PaymentState.accepted)], ['a', 'b']), {'a': 0, 'b': 0});
      expect(balances([rent, payment(PaymentState.proposed)], ['a', 'b']), {'a': 4000, 'b': -4000});
      expect(balances([rent, payment(PaymentState.rejected)], ['a', 'b']), {'a': 4000, 'b': -4000});
    });

    test('un pago no cuenta como gasto del mes', () {
      final summary = summarizeMonth([rent, payment(PaymentState.accepted)], '2026-12', ['a', 'b']);
      expect(summary.count, 1);
      expect(summary.totalCents, 8000);
    });
  });
}
