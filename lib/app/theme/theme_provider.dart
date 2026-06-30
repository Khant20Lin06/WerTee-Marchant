import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kThemeKey = 'wt_theme';

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.light; // light by default until prefs load

  /// Called once from App after SharedPreferences is ready.
  void init(SharedPreferences prefs) {
    final stored = prefs.getString(_kThemeKey);
    state = stored == 'dark' ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> toggle(SharedPreferences prefs) async {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    state = next;
    await prefs.setString(_kThemeKey, next == ThemeMode.dark ? 'dark' : 'light');
  }

  Future<void> setMode(ThemeMode mode, SharedPreferences prefs) async {
    state = mode;
    await prefs.setString(_kThemeKey, mode == ThemeMode.dark ? 'dark' : 'light');
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
