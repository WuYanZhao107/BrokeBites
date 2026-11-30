import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/lang.dart';

/// 本地偏好：收藏、主题模式、界面语言。MVP 阶段不做账号，数据只存在当前设备的浏览器里。
class PreferencesStore {
  PreferencesStore({SharedPreferencesAsync? prefs})
      : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  static const String _favoritesKey = 'favorites.v1';
  static const String _themeModeKey = 'themeMode.v1';
  static const String _langKey = 'lang.v1';

  Future<Set<String>> loadFavorites() async {
    final ids = await _prefs.getStringList(_favoritesKey);
    return ids?.toSet() ?? <String>{};
  }

  Future<void> saveFavorites(Set<String> ids) =>
      _prefs.setStringList(_favoritesKey, ids.toList(growable: false));

  Future<ThemeMode> loadThemeMode() async {
    final name = await _prefs.getString(_themeModeKey);
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == name,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> saveThemeMode(ThemeMode mode) =>
      _prefs.setString(_themeModeKey, mode.name);

  /// 没设置过时返回 null（跟随系统语言）。
  Future<AppLang?> loadLang() async =>
      AppLang.fromCode(await _prefs.getString(_langKey));

  Future<void> saveLang(AppLang lang) => _prefs.setString(_langKey, lang.code);
}
