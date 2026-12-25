import 'package:cuadra/core/art/art_painter.dart';
import 'package:cuadra/core/art/art_picker.dart';
import 'package:cuadra/core/art/art_specs.dart';
import 'package:cuadra/core/theme/app_colors.dart';
import 'package:cuadra/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final set in ArtSet.values) {
    testWidgets('el selector de portadas de ${set.name} enseña cada portada con su tamaño, no una raya', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.light, AccentId.esmeralda),
          home: Scaffold(
            body: ArtPicker(set: set, value: artSpecs[set]!.first.id, onChanged: (_) {}),
          ),
        ),
      );
      final surfaces = find.byType(ArtSurface);
      expect(surfaces, findsNWidgets(artSpecs[set]!.length));
      for (final surface in surfaces.evaluate()) {
        final size = tester.getSize(find.byElementPredicate((e) => e == surface));
        expect(size.width, greaterThanOrEqualTo(60), reason: 'ancho de la portada');
        expect(size.height, greaterThanOrEqualTo(52), reason: 'alto de la portada');
      }
    });
  }
}
