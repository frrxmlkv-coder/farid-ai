import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/strings.dart';

class SettingsProvider extends ChangeNotifier {
  static const _kLang = 'lang';
  static const _kTheme = 'theme';

  String _lang = 'uz';
  ThemeMode _themeMode = ThemeMode.dark;

  String get lang => _lang;
  ThemeMode get themeMode => _themeMode;

  String t(String key) => S.of(_lang, key);

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _lang = p.getString(_kLang) ?? 'uz';
    if (!S.supported.contains(_lang)) _lang = 'uz';
    _themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == p.getString(_kTheme),
      orElse: () => ThemeMode.dark,
    );
    notifyListeners();
  }

  Future<void> setLang(String lang) async {
    if (!S.supported.contains(lang) || lang == _lang) return;
    _lang = lang;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setString(_kLang, lang);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setString(_kTheme, mode.name);
  }
}
