import 'package:shared_preferences/shared_preferences.dart';

class SettingsRepository {
  SettingsRepository(this._preferences);
  final SharedPreferences _preferences;
  static const _themeKey = 'dark_theme';
  bool get isDark => _preferences.getBool(_themeKey) ?? false;
  Future<void> saveDarkTheme(bool value) async {
    if (!await _preferences.setBool(_themeKey, value)) {
      throw StateError('Theme was not saved');
    }
  }
}
