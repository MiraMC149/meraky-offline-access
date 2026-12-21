import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SETTINGS AND FLAGS -> SharedPreferences.
///
/// Plain text on disk. Never put tokens, emails or names in here.
class PrefsStore {
  PrefsStore(this._prefs);

  final SharedPreferences _prefs;

  static const _onboardingKey = 'onboarding_done';
  static const _themeKey = 'theme_mode';
  static const _hasRunKey = 'has_run_before';
  static const _cacheMetaKey = 'user_cache_meta';

  static Future<PrefsStore> open() async =>
      PrefsStore(await SharedPreferences.getInstance());

  bool get onboardingDone => _prefs.getBool(_onboardingKey) ?? false;
  Future<void> setOnboardingDone() => _prefs.setBool(_onboardingKey, true);

  bool get hasRunBefore => _prefs.getBool(_hasRunKey) ?? false;
  Future<void> markHasRun() => _prefs.setBool(_hasRunKey, true);

  ThemeMode get themeMode => switch (_prefs.getString(_themeKey)) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
  Future<void> setThemeMode(ThemeMode mode) =>
      _prefs.setString(_themeKey, mode.name);

  /// When the task list was last downloaded. Used to judge how old the cache is.
  DateTime? get lastSync {
    final ms = _prefs.getInt(_cacheMetaKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> setLastSync(DateTime time) =>
      _prefs.setInt(_cacheMetaKey, time.millisecondsSinceEpoch);
  Future<void> clearCacheMeta() => _prefs.remove(_cacheMetaKey);

  Future<void> clear() => _prefs.clear();

  /// For the storage inspector screen.
  Map<String, Object?> dump() => {
    for (final key in _prefs.getKeys()) key: _prefs.get(key),
  };
}
