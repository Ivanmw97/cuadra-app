import '../core/format/dates.dart';
import '../data/repositories/memory_repository.dart';
import '../data/repositories/repository.dart';
import '../data/repositories/spaces_repository.dart';
import '../domain/logic/split.dart';
import '../domain/models/account.dart';
import '../domain/models/budget.dart';
import '../domain/models/category.dart';
import '../domain/models/debt.dart';
import '../domain/models/goal.dart';
import '../domain/models/movement.dart';
import '../domain/models/space.dart';

const mockProfile = <String, Object?>{
  'email': 'dani@cuadra.demo',
  'first_name': 'Daniel',
  'last_name': 'Ortega',
  'alias': 'Dani',
  'avatar_id': 'zorro',
  'onboarded': true,
};

// Todas las fechas se calculan desde hoy para que la demostración siempre se vea al día.
Repositories buildMockRepositories() {
  final now = DateTime.now();
  final thisMonth = currentMonth(now);
  String day(int offset) => toDateKey(now.subtract(Duration(days: offset)));
  String monthDay(int monthsAgo, int d) {
    final m = shiftMonth(thisMonth, -monthsAgo);
    return '$m-${d.toString().padLeft(2, '0')}';
  }

  const categories = [
    Category(id: 'c-vivienda', name: 'Vivienda', type: MovementType.expense, color: 3, icon: 'casa'),
    Category(id: 'c-comida', name: 'Comida', type: MovementType.expense, color: 0, icon: 'comida'),
    Category(id: 'c-transporte', name: 'Transporte', type: MovementType.expense, color: 1, icon: 'transporte'),
    Category(id: 'c-ocio', name: 'Ocio', type: MovementType.expense, color: 2, icon: 'ocio'),
    Category(id: 'c-salud', name: 'Salud', type: MovementType.expense, color: 6, icon: 'salud'),
    Category(id: 'c-subs', name: 'Suscripciones', type: MovementType.expense, color: 5, icon: 'tele'),
    Category(id: 'c-otros', name: 'Otros', type: MovementType.expense, color: 4),
    Category(id: 'c-nomina', name: 'Nómina', type: MovementType.income, color: 0, icon: 'trabajo'),
    Category(id: 'c-extra', name: 'Otros ingresos', type: MovementType.income, color: 1, icon: 'dinero'),
    Category(id: 'c-deudas', name: 'Deudas', type: MovementType.expense, color: 3, icon: 'banco'),
    Category(id: 'c-ahorro', name: 'Ahorro', type: MovementType.expense, color: 0, icon: 'hucha'),
  ];

  const accounts = [
    Account(
      id: 'a-main',
      name: 'Cuenta principal',
      kind: AccountKind.checking,
      initialCents: 120000,
      color: 0,
      bank: 'CaixaBank',
      main: true,
      initialSet: true,
    ),
    Account(id: 'a-save', name: 'Ahorro', kind: AccountKind.savings, initialCents: 180000, color: 1, bank: 'Unicaja', initialSet: true),
    Account(id: 'a-cash', name: 'Efectivo', kind: AccountKind.cash, initialCents: 6000, color: 4, initialSet: true),
  ];

  var n = 0;
  Movement mv(MovementType type, String desc, String cat, int cents, String date, {String? account, String? cardId}) => Movement(
    id: 'm${n++}',
    type: type,
    description: desc,
    categoryId: cat,
    amountCents: cents,
    date: date,
    accountId: account,
    cardId: cardId,
  );
  Movement out(String desc, String cat, int cents, String date, {String? account, String? cardId}) =>
      mv(MovementType.expense, desc, cat, cents, date, account: account, cardId: cardId);
  Movement inc(String desc, String cat, int cents, String date) => mv(MovementType.income, desc, cat, cents, date);

  final movements = <Movement>[
    for (var back = 0; back < 4; back++) ...[
      inc('Nómina', 'c-nomina', 215000, monthDay(back, 1)),
      out('Alquiler', 'c-vivienda', 62000, monthDay(back, 2)),
      out('Luz', 'c-vivienda', 4850 + back * 310, monthDay(back, 8)),
      out('Netflix', 'c-subs', 1299, monthDay(back, 5)),
      out('Spotify', 'c-subs', 1099, monthDay(back, 6)),
      out('Mercadona', 'c-comida', 8640 - back * 420, monthDay(back, 10)),
      out('Mercadona', 'c-comida', 7215 + back * 180, monthDay(back, 19)),
      out('Gasolina', 'c-transporte', 5200, monthDay(back, 12)),
      out('Cena con amigos', 'c-ocio', 3850 + back * 250, monthDay(back, 14)),
      out('Farmacia', 'c-salud', 1890, monthDay(back, 17)),
      out('Cine', 'c-ocio', 2400, monthDay(back, 21)),
    ],
    inc('Venta de segunda mano', 'c-extra', 4500, day(3)),
    out('Café', 'c-comida', 280, day(0), account: 'a-cash'),
    out('Taxi', 'c-transporte', 1350, day(1)),
    out('Compra semanal', 'c-comida', 4218, day(2)),
    out('Amazon', 'c-otros', 2699, day(4), cardId: 'd-visa'),
    out('Restaurante', 'c-ocio', 5240, day(5), cardId: 'd-visa'),
    out('Auriculares', 'c-otros', 3910, day(7), cardId: 'd-amex'),
  ].where((m) => m.date.compareTo(today(now)) <= 0).toList();

  final budgets = <Budget>[
    const Budget(id: 'b1', categoryId: 'c-comida', limitCents: 40000),
    const Budget(id: 'b2', categoryId: 'c-ocio', limitCents: 15000),
    const Budget(id: 'b3', categoryId: 'c-transporte', limitCents: 12000),
  ];

  final debts = <Debt>[
    Debt(
      id: 'd-visa',
      name: 'Visa Santander',
      kind: DebtKind.card,
      balanceCents: 58020,
      limitCents: 200000,
      minPaymentCents: 6000,
      dueDay: 5,
      lender: 'Santander',
      skin: 'esmeralda',
      closedThrough: shiftMonth(thisMonth, -1),
      plans: [
        FinancingPlan(id: 'p1', name: 'Móvil nuevo', totalCents: 72000, months: 12, startMonth: shiftMonth(thisMonth, -4)),
        FinancingPlan(id: 'p2', name: 'Nevera', totalCents: 39000, months: 12, startMonth: shiftMonth(thisMonth, -8)),
      ],
    ),
    Debt(
      id: 'd-amex',
      name: 'Amex Gold',
      kind: DebtKind.card,
      balanceCents: 0,
      limitCents: 400000,
      dueDay: 12,
      skin: 'lingote',
      closedThrough: shiftMonth(thisMonth, -1),
      plans: const [],
    ),
    Debt(
      id: 'd-car',
      name: 'Préstamo del coche',
      kind: DebtKind.loan,
      balanceCents: 842000,
      aprPercent: 6.5,
      minPaymentCents: 21500,
      dueDay: 1,
      lender: 'CaixaBank',
      skin: 'asfalto',
      icon: 'coche',
      closedThrough: shiftMonth(thisMonth, -1),
    ),
    Debt(
      id: 'd-victor',
      name: 'Deuda con Marcos',
      kind: DebtKind.other,
      balanceCents: 30000,
      skin: 'coral',
      icon: 'familia',
      lender: 'Marcos',
      closedThrough: shiftMonth(thisMonth, -1),
    ),
  ];

  const goals = [
    Goal(
      id: 'g-japon',
      name: 'Viaje a Japón',
      targetCents: 400000,
      savedCents: 184000,
      skin: 'oceano',
      icon: 'viaje',
      monthlyCents: 15000,
      contribDay: 1,
    ),
    Goal(id: 'g-colchon', name: 'Colchón', targetCents: 100000, savedCents: 110000, skin: 'menta', icon: 'banco'),
    Goal(id: 'g-bici', name: 'Bici nueva', targetCents: 90000, savedCents: 24000, skin: 'amanecer', icon: 'transporte'),
  ];

  return memoryRepositories(movements: movements, accounts: accounts, categories: categories, budgets: budgets, debts: debts, goals: goals);
}

// Espacios de la demostración: el usuario ficticio (`demo`) comparte un viaje con dos personas.
MemorySpacesRepository buildMockSpaces() {
  final now = DateTime.now();
  String day(int offset) => toDateKey(now.subtract(Duration(days: offset)));
  const space = Space(
    id: 'viaje',
    name: 'Viaje a Dublín',
    ownerId: 'demo',
    memberIds: ['demo', 'maria', 'jona'],
    members: {
      'demo': SpaceMember(name: 'Dani', email: 'dani@cuadra.demo'),
      'maria': SpaceMember(name: 'Lucía', email: 'lucia@cuadra.demo'),
      'jona': SpaceMember(name: 'Pablo', email: 'pablo@cuadra.demo'),
    },
  );
  const invited = Space(
    id: 'piso',
    name: 'Piso compartido',
    ownerId: 'maria',
    memberIds: ['maria'],
    members: {'maria': SpaceMember(name: 'Lucía', email: 'lucia@cuadra.demo')},
    invitedEmails: ['dani@cuadra.demo'],
    kind: SpaceKind.ongoing,
  );
  return MemorySpacesRepository(
    spaces: const [space, invited],
    expenses: {
      'viaje': [
        SharedExpense(
          id: 'e1',
          description: 'Hotel',
          amountCents: 12800,
          paidBy: 'demo',
          date: day(6),
          split: equalSplit(12800, space.memberIds),
        ),
        SharedExpense(
          id: 'e2',
          description: 'Cena Temple Bar',
          amountCents: 5450,
          paidBy: 'maria',
          date: day(5),
          split: equalSplit(5450, space.memberIds),
        ),
        SharedExpense(
          id: 'e3',
          description: 'Taxi aeropuerto',
          amountCents: 3200,
          paidBy: 'jona',
          date: day(5),
          split: equalSplit(3200, space.memberIds),
        ),
      ],
    },
  );
}
