import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(),
);

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ThemeModeNotifier(prefs);
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  final SharedPreferences _prefs;

  ThemeModeNotifier(this._prefs)
      : super(
          _prefs.getBool('darkMode') == true ? ThemeMode.dark : ThemeMode.light,
        );

  void toggle() => setDarkMode(state != ThemeMode.dark);

  void setDarkMode(bool isDark) {
    state = isDark ? ThemeMode.dark : ThemeMode.light;
    _prefs.setBool('darkMode', isDark);
  }
}

final themePaletteProvider =
    StateNotifierProvider<ThemePaletteNotifier, AppPalette>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ThemePaletteNotifier(prefs);
});

class ThemePaletteNotifier extends StateNotifier<AppPalette> {
  final SharedPreferences _prefs;

  ThemePaletteNotifier(this._prefs)
      : super(
          _prefs.getString('themePalette') == 'colorful'
              ? AppPalette.colorful
              : AppPalette.monochrome,
        );

  void setPalette(AppPalette palette) {
    state = palette;
    _prefs.setString(
      'themePalette',
      palette == AppPalette.colorful ? 'colorful' : 'monochrome',
    );
  }
}

final defaultFeedSingleColumnProvider =
    StateNotifierProvider<DefaultFeedLayoutNotifier, bool>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return DefaultFeedLayoutNotifier(prefs);
});

class DefaultFeedLayoutNotifier extends StateNotifier<bool> {
  final SharedPreferences _prefs;

  DefaultFeedLayoutNotifier(this._prefs)
      : super(_prefs.getBool('defaultSingleColumn') == true);

  void setSingleColumn(bool singleColumn) {
    state = singleColumn;
    _prefs.setBool('defaultSingleColumn', singleColumn);
  }
}
