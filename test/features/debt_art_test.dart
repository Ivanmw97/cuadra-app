import 'package:cuadra/core/art/art_specs.dart';
import 'package:cuadra/core/format/dates.dart';
import 'package:cuadra/core/theme/app_colors.dart';
import 'package:cuadra/core/theme/app_theme.dart';
import 'package:cuadra/core/theme/contrast.dart';
import 'package:cuadra/data/repositories/memory_repository.dart';
import 'package:cuadra/dev/mock_data.dart';
import 'package:cuadra/domain/logic/statements.dart';
import 'package:cuadra/domain/models/debt.dart';
import 'package:cuadra/features/debts/debt_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('en tema $brightness el texto de la tarjeta de crédito se lee sobre el fondo de su portada (4,5:1)', (tester) async {
      final repos = buildMockRepositories();
      final debt = (repos.debts as MemoryRepository<Debt>).items.firstWhere((d) => d.isCard);
      final view = DebtView(debt, const [], today());
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(brightness, AccentId.esmeralda),
          home: Scaffold(body: CreditCardArt(view: view)),
        ),
      );
      final base = artOf(ArtSet.card, debtSkinId(debt)).base;
      final label = tester.widget<Text>(find.text('Deuda financiada')).style!.color!;
      final amount = tester.widget<Text>(find.textContaining('€').first).style!.color!;
      expect(contrastRatio(Color.alphaBlend(label, base), base), greaterThanOrEqualTo(4.5), reason: 'etiqueta «Deuda financiada»');
      expect(contrastRatio(Color.alphaBlend(amount, base), base), greaterThanOrEqualTo(4.5), reason: 'importe');
      final bar = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
      expect(contrastRatio(bar.valueColor!.value!, base), greaterThanOrEqualTo(4.5), reason: 'relleno de la barra');
    });
  }
}
