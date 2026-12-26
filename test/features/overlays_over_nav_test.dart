import 'package:cuadra/core/ui/overlays.dart' show PillChip;
import 'package:cuadra/features/accounts/account_card.dart';
import 'package:cuadra/features/debts/debt_art.dart';
import 'package:cuadra/features/debts/debt_detail_screen.dart';
import 'package:cuadra/features/profile/profile_screen.dart';
import 'package:cuadra/features/transactions/movement_tile.dart';
import 'package:cuadra/features/transactions/scope_filter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fonts.dart';
import '../support/harness.dart';

// Un recorrido: lo que se pulsa para llegar a la pantalla (`reach`), lo que abre la hoja o pantalla de crear/editar (`open`), qué la cubre
// (`cover`) y su último botón o campo (`last`, opcional). Todo ocurre en la aplicación real, con su shell y su navegador raíz.
class Flow {
  const Flow(this.name, {required this.reach, required this.open, required this.cover, this.last, this.tab = 0, this.checkMargin = true});

  final String name;
  final int tab;
  final List<Finder Function()> reach;
  final Finder Function() open;
  final Finder Function() cover;
  final Finder Function()? last;
  final bool checkMargin;
}

Finder sheet() => find.byType(BottomSheet);

final flows = <Flow>[
  // Resumen
  Flow(
    'Nuevo movimiento (+)',
    reach: [],
    open: () => find.byKey(const Key('nav-add')),
    cover: sheet,
    last: () => find.text('Guardar gasto'),
  ),
  Flow(
    'Nuevo movimiento → categoría',
    reach: [() => find.byKey(const Key('nav-add'))],
    open: () => find.text('Vivienda'),
    cover: () => sheet().last,
    last: () => find.byType(ListTile),
  ),
  Flow(
    'Nuevo movimiento → cuenta',
    reach: [() => find.byKey(const Key('nav-add'))],
    open: () => find.text('Cuenta principal'),
    cover: () => sheet().last,
    last: () => find.byType(ListTile),
  ),
  Flow(
    'Nuevo movimiento → fecha',
    reach: [() => find.byKey(const Key('nav-add'))],
    open: () => find.text('Hoy'),
    cover: () => find.byType(Dialog),
    checkMargin: false,
  ),
  Flow('Resumen → mes', reach: [], open: () => find.byType(PillChip).last, cover: sheet, last: () => find.byType(ListTile)),
  Flow('Resumen → cuenta', reach: [], open: () => find.byType(PillChip).first, cover: sheet, last: () => find.byType(ListTile)),
  Flow('Editar movimiento', reach: [], open: () => find.byType(MovementTile).first, cover: sheet, last: () => find.text('Guardar cambios')),
  Flow(
    'Editar perfil',
    reach: [],
    open: () => find.text('Dani'),
    cover: () => find.byType(ProfileScreen),
    last: () => find.text('Guardar'),
  ),
  // Movimientos
  Flow(
    'Movimientos → filtros',
    tab: 1,
    reach: [],
    open: () => find.byType(FilterButton),
    cover: sheet,
    last: () => find.text('Quitar filtros'),
  ),
  Flow(
    'Movimientos → editar movimiento',
    tab: 1,
    reach: [],
    open: () => find.byType(MovementTile).first,
    cover: sheet,
    last: () => find.text('Guardar cambios'),
  ),
  // Espacios
  Flow(
    'Nuevo espacio',
    tab: 2,
    reach: [],
    open: () => find.byTooltip('Nuevo espacio'),
    cover: sheet,
    last: () => find.text('Crear espacio'),
  ),
  Flow('Invitaciones', tab: 2, reach: [], open: () => find.text('1 invitación pendiente'), cover: sheet, last: () => find.text('Rechazar')),
  Flow(
    'Añadir gasto en un espacio',
    tab: 2,
    reach: [() => find.text('Viaje a Dublín')],
    open: () => find.text('Añadir gasto'),
    cover: sheet,
    last: () => find.text('Guardar gasto'),
  ),
  Flow(
    'Registrar pago en un espacio',
    tab: 2,
    reach: [() => find.text('Viaje a Dublín')],
    open: () => find.text('Registrar pago'),
    cover: sheet,
    last: () => find.text('Registrar pago'),
  ),
  Flow(
    'Marcar un espacio como pagado',
    tab: 2,
    reach: [() => find.text('Viaje a Dublín')],
    open: () => find.text('Marcar todo como pagado'),
    cover: sheet,
    last: () => find.text('Marcar como pagado'),
  ),
  Flow(
    'Miembros de un espacio',
    tab: 2,
    reach: [() => find.text('Viaje a Dublín')],
    open: () => find.byTooltip('Miembros y ajustes'),
    cover: sheet,
    last: () => find.text('Borrar espacio'),
  ),
  // Más
  Flow(
    'Nueva cuenta',
    tab: 3,
    reach: [() => find.text('Cuentas')],
    open: () => roundButton('Nueva cuenta'),
    cover: sheet,
    last: () => find.text('Guardar'),
  ),
  Flow(
    'Nueva cuenta → tipo',
    tab: 3,
    reach: [() => find.text('Cuentas'), () => roundButton('Nueva cuenta')],
    open: () => find.byIcon(Icons.expand_more).first,
    cover: () => sheet().last,
    last: () => find.byType(ListTile),
  ),
  Flow(
    'Editar cuenta',
    tab: 3,
    reach: [() => find.text('Cuentas')],
    open: () => find.byType(AccountCard).last,
    cover: sheet,
    last: () => find.text('Guardar'),
  ),
  Flow(
    'Traspasar dinero',
    tab: 3,
    reach: [() => find.text('Cuentas')],
    open: () => find.text('Traspasar'),
    cover: sheet,
    last: () => find.text('Traspasar').last,
  ),
  Flow(
    'Nueva tarjeta o préstamo',
    tab: 3,
    reach: [() => find.text('Deudas')],
    open: () => roundButton('Nueva tarjeta'),
    cover: sheet,
    last: () => find.text('Guardar'),
  ),
  Flow(
    'Detalle de una deuda',
    tab: 3,
    reach: [() => find.text('Deudas')],
    open: () => find.byType(CreditCardArt).first,
    cover: () => find.byType(DebtDetailScreen),
    last: () => find.text('Registrar pago'),
  ),
  Flow(
    'Registrar pago de una deuda',
    tab: 3,
    reach: [() => find.text('Deudas'), () => find.byType(CreditCardArt).first],
    open: () => find.text('Registrar pago'),
    cover: sheet,
    last: () => find.text('Registrar'),
  ),
  Flow(
    'Financiar parte de una deuda',
    tab: 3,
    reach: [() => find.text('Deudas'), () => find.byType(CreditCardArt).first],
    open: () => find.text('Financiar parte'),
    cover: sheet,
    last: () => find.text('Guardar'),
  ),
  Flow(
    'Editar una deuda',
    tab: 3,
    reach: [() => find.text('Deudas'), () => find.byType(CreditCardArt).first],
    open: () => find.byTooltip('Editar'),
    cover: sheet,
    last: () => find.text('Guardar'),
  ),
  Flow(
    'Nueva meta de ahorro',
    tab: 3,
    reach: [() => find.text('Ahorros')],
    open: () => roundButton('Nueva meta'),
    cover: sheet,
    last: () => find.text('Guardar'),
  ),
  Flow(
    'Aportar a una meta',
    tab: 3,
    reach: [() => find.text('Ahorros')],
    open: () => find.text('Aportar').first,
    cover: sheet,
    last: () => find.text('Aportar'),
  ),
  Flow(
    'Nuevo presupuesto',
    tab: 3,
    reach: [() => find.text('Presupuestos')],
    open: () => roundButton('Nuevo presupuesto'),
    cover: sheet,
    last: () => find.text('Guardar'),
  ),
  Flow(
    'Editar presupuesto',
    tab: 3,
    reach: [() => find.text('Presupuestos')],
    open: () => find.text('Comida'),
    cover: sheet,
    last: () => find.text('Guardar'),
  ),
  Flow(
    'Nueva categoría',
    tab: 3,
    reach: [() => find.text('Categorías')],
    open: () => roundButton('Nueva categoría'),
    cover: sheet,
    last: () => find.text('Guardar'),
  ),
  Flow(
    'Editar categoría',
    tab: 3,
    reach: [() => find.text('Categorías')],
    open: () => find.text('Vivienda'),
    cover: sheet,
    last: () => find.text('Guardar'),
  ),
  Flow(
    'Editar perfil desde Más',
    tab: 3,
    reach: [],
    open: () => find.text('Editar perfil'),
    cover: () => find.byType(ProfileScreen),
    last: () => find.text('Guardar'),
  ),
  Flow(
    'Cambiar contraseña',
    tab: 3,
    reach: [() => find.text('Editar perfil')],
    open: () => find.text('Cambiar contraseña'),
    cover: sheet,
    last: () => find.text('Cambiar'),
  ),
];

void main() {
  setUpAll(loadRealisticFonts);

  for (final phone in const [samsung, narrow]) {
    for (final flow in flows) {
      testWidgets('${flow.name} a $phone: la barra y el + quedan cubiertos y sin pulsar, y vuelven al cerrar sin cambiar de pestaña', (
        tester,
      ) async {
        await pumpApp(tester, phone);
        if (flow.tab != 0) await tester.tap(find.byKey(Key('nav-tab-${flow.tab}')));
        await tester.pumpAndSettle();
        for (final step in flow.reach) {
          await tapReachable(tester, step());
        }
        final where = location(tester);
        for (final key in navKeys) {
          // Con la pantalla de destino dentro del shell la barra sigue ahí; solo se comprueba al abrir la hoja o pantalla.
          // Con una pantalla opaca encima (perfil, detalle) la barra queda fuera de escena, pero existe.
          expect(find.byKey(key, skipOffstage: false), findsOneWidget, reason: 'la barra existe: $key');
        }

        await tapReachable(tester, flow.open());

        for (final key in navKeys) {
          expect(
            find.byKey(key, skipOffstage: false).hitTestable(),
            findsNothing,
            reason: 'con «${flow.name}» abierta $key no se puede pulsar',
          );
        }
        final plus = tester.getRect(find.byKey(const Key('nav-add'), skipOffstage: false));
        expect(tester.getRect(flow.cover()).top, lessThanOrEqualTo(plus.top), reason: 'lo abierto cubre la barra y el botón +');

        if (flow.last != null && flow.checkMargin) {
          await scrollToEnd(tester);
          final target = flow.last!().last;
          expect(
            tester.getRect(target).bottom,
            lessThanOrEqualTo(phone.height - 48 - 16 + 0.5),
            reason: 'el último elemento queda sobre la barra de gestos con 16 dp',
          );
          expect(target.hitTestable(), findsOneWidget, reason: 'el último elemento se puede pulsar');
        }

        // Cierra todo lo abierto encima (selectores y pantallas de detalle incluidos).
        bool overlayOpen() =>
            sheet().evaluate().isNotEmpty ||
            find.byType(Dialog).evaluate().isNotEmpty ||
            find.byType(ProfileScreen).evaluate().isNotEmpty ||
            find.byType(DebtDetailScreen).evaluate().isNotEmpty;
        for (var i = 0; i < 6 && overlayOpen(); i++) {
          await goBack(tester);
        }
        expect(location(tester), where, reason: 'se conserva la pestaña y la pantalla de debajo');
        // La barra en sí queda bajo sus pestañas y el botón +: se comprueba que estos vuelven a recibir pulsaciones.
        for (final key in navKeys.where((k) => k != const Key('nav-bar'))) {
          expect(find.byKey(key).hitTestable(), findsOneWidget, reason: 'al cerrar, $key vuelve');
        }
      });
    }
  }
}
