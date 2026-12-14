import 'package:cuadra/core/theme/app_colors.dart';
import 'package:cuadra/core/theme/theme_prefs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('AccentId.parse cae en esmeralda con valores desconocidos', () {
    expect(AccentId.parse('azul'), AccentId.azul);
    expect(AccentId.parse('nada'), AccentId.esmeralda);
    expect(AccentId.parse(null), AccentId.esmeralda);
  });

  test('las preferencias de tema se guardan y se recuperan', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);

    expect(container.read(themePrefsProvider).mode, ThemeMode.system);

    await container.read(themePrefsProvider.notifier).setMode(ThemeMode.dark);
    await container.read(themePrefsProvider.notifier).setAccent(AccentId.violeta);

    final again = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(again.dispose);
    expect(again.read(themePrefsProvider).mode, ThemeMode.dark);
    expect(again.read(themePrefsProvider).accent, AccentId.violeta);
  });
}
