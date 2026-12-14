import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_colors.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider se sobrescribe en main()'),
);

class ThemePrefs {
  const ThemePrefs({this.mode = ThemeMode.system, this.accent = AccentId.esmeralda});

  final ThemeMode mode;
  final AccentId accent;
}

// El tema se guarda en el dispositivo, igual que en la web, no en la cuenta.
class ThemePrefsNotifier extends Notifier<ThemePrefs> {
  static const _modeKey = 'theme';
  static const _accentKey = 'accent';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  ThemePrefs build() {
    final mode = switch (_prefs.getString(_modeKey)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    return ThemePrefs(mode: mode, accent: AccentId.parse(_prefs.getString(_accentKey)));
  }

  Future<void> setMode(ThemeMode mode) async {
    state = ThemePrefs(mode: mode, accent: state.accent);
    await _prefs.setString(_modeKey, mode.name);
  }

  Future<void> setAccent(AccentId accent) async {
    state = ThemePrefs(mode: state.mode, accent: accent);
    await _prefs.setString(_accentKey, accent.name);
  }
}

final themePrefsProvider = NotifierProvider<ThemePrefsNotifier, ThemePrefs>(ThemePrefsNotifier.new);
