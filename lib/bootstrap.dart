import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/theme/theme_prefs.dart';

// Arranque común de las dos versiones; solo cambia lo que se sobrescribe.
Future<void> runCuadra({List<Override> overrides = const []}) async {
  final prefs = await SharedPreferences.getInstance();
  runApp(ProviderScope(overrides: [sharedPreferencesProvider.overrideWithValue(prefs), ...overrides], child: const CuadraApp()));
}
