import 'package:cuadra/core/theme/app_colors.dart';
import 'package:cuadra/core/theme/app_theme.dart';
import 'package:cuadra/features/shell/floating_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host({
  required double width,
  double scale = 1.15,
  required int index,
  required ValueChanged<int> onSelect,
  bool open = false,
  VoidCallback? onAdd,
}) {
  return MaterialApp(
    theme: buildTheme(Brightness.light, AccentId.esmeralda),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(size: Size(width, 800), textScaler: TextScaler.linear(scale), disableAnimations: true),
      child: child!,
    ),
    home: Scaffold(
      body: Stack(
        children: [
          FloatingBar(index: index, onSelect: onSelect),
          FloatingAddButton(onTap: onAdd ?? () {}),
        ],
      ),
    ),
  );
}

void main() {
  for (final width in [320.0, 360.0, 390.0]) {
    testWidgets('la barra cabe sin desbordar a $width px con fuente grande y los destinos miden 44 o más', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(host(width: width, index: 0, onSelect: (_) {}));

      expect(tester.takeException(), isNull);
      for (final label in ['Resumen', 'Movimientos', 'Espacios', 'Más', 'Nuevo movimiento']) {
        final size = tester.getSize(find.bySemanticsLabel(label));
        expect(size.width, greaterThanOrEqualTo(44), reason: label);
        expect(size.height, greaterThanOrEqualTo(44), reason: label);
      }
    });
  }

  testWidgets('el botón + queda centrado y no se mueve al cambiar de pestaña', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var index = 0;
    late StateSetter set;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          set = setState;
          return host(width: 390, index: index, onSelect: (i) => setState(() => index = i));
        },
      ),
    );

    final before = tester.getCenter(find.bySemanticsLabel('Nuevo movimiento'));
    expect(before.dx, 195);
    await tester.tap(find.bySemanticsLabel('Espacios'));
    await tester.pumpAndSettle();
    expect(index, 2);
    expect(tester.getCenter(find.bySemanticsLabel('Nuevo movimiento')), before);
    set(() {});
  });
}
