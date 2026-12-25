# Modelo de Firestore (compartido con la web)

Autenticación con correo y Google. Los datos personales cuelgan de `users/{uid}`; los espacios compartidos, de la colección raíz `spaces`. La configuración del proyecto de Firebase está en [firebase.md](firebase.md).

## Reglas generales

- Importes en céntimos enteros, en euros.
- Fechas como texto `AAAA-MM-DD`.
- Los campos opcionales se omiten; no se guardan como `null`.
- Solo se escriben los campos de cada colección, así la web no pierde nada que la móvil no conozca.

## `users/{uid}` (perfil)

`email`, `first_name`, `last_name`, `alias`, `avatar_id`, `avatar_color`, `avatar_photo`, `currency`, `theme`, `onboarded`.

## `users/{uid}/transactions` (Movement)

| Campo | Notas |
|---|---|
| `type` | `income` o `expense` |
| `description`, `categoryId`, `amountCents`, `date` | obligatorios |
| `accountId` | sin él, el movimiento es de la cuenta principal |
| `cardId` | gasto con tarjeta: cuenta al comprar, sale de la cuenta al cobrar la tarjeta |
| `statementOf` | cargo mensual de una tarjeta: mueve dinero, no es gasto nuevo |
| `transferId` | las dos mitades de un traspaso lo comparten (categoría «Traspasos») |
| `loanOf`, `spaceId`, `spaceExpenseId`, `recurringId`, `goalId`, `debtId` | enlaces con secciones que la móvil aún no tiene |

## `users/{uid}/accounts`

`name`, `kind` (corriente, efectivo, ahorro, otra), `initialCents`, `color`, `icon`, `bank`, `main`, `initialSet`, `archived`.

Saldo de una cuenta = `initialCents` + suma de `cashDelta` de sus movimientos (ingreso suma, gasto resta, 0 si lleva `cardId`).

## `users/{uid}/categories`

`name`, `type`, `color` (0 a 7), `icon`.

## `users/{uid}/budgets`

`categoryId`, `limitCents`. Un límite mensual por categoría que se repite cada mes.

## `users/{uid}/debts`, `goals` y `recurring`

- `debts`: tarjetas de crédito y préstamos (`kind`, `balanceCents`, `limitCents`, `minPaymentCents`, `dueDay`, `lender`, `skin`, `plans` de financiación, `closedThrough`).
- `goals`: metas de ahorro (`name`, `targetCents`, `savedCents`, `monthlyCents`, `contribDay`, `skin`, `icon`).
- `recurring` (gastos fijos): la móvil aún no los edita; al borrar una cuenta solo cambia su `accountId`.

## `spaces/{id}` (espacios compartidos)

`name`, `ownerId`, `memberIds`, `members` (mapa `uid → {name, email}`), `invitedEmails` (en minúsculas), `skin`, `icon`, `kind` (`ongoing` o `project`).

Subcolección `spaces/{id}/expenses`: `description`, `amountCents`, `paidBy`, `date`, `split` (mapa `uid → céntimos`, suma exactamente `amountCents`), `status` (`pending`, `paid` o `settled`), `notes` y, si es un pago entre miembros, `payment` (`to` y `state`: `proposed`, `accepted` o `rejected`).

Un movimiento personal enlazado a un gasto compartido lleva `spaceId` y `spaceExpenseId`.

## Qué cuenta como ingreso o gasto

- `isMovementOfMoney`: traspasos, préstamos recibidos y reembolsos de espacios. Mueven dinero, no son ingresos ni gastos.
- `isSpending`: gasto que no es cargo de tarjeta ni movimiento de dinero.
- `isCashOut`: gasto sin tarjeta, es decir, el que baja el saldo.
