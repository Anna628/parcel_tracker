import 'package:shared_preferences/shared_preferences.dart';

/// Мова інтерфейсу застосунку.
enum AppLanguage { en, uk }

/// Налаштування, що зберігаються на пристрої між запусками.
class AppSettings {
  const AppSettings({
    this.language = AppLanguage.en,
    this.darkTheme = false,
    this.statusNotifications = true,
  });

  final AppLanguage language;
  final bool darkTheme;
  final bool statusNotifications;

  AppSettings copyWith({AppLanguage? language, bool? darkTheme, bool? statusNotifications}) => AppSettings(
        language: language ?? this.language,
        darkTheme: darkTheme ?? this.darkTheme,
        statusNotifications: statusNotifications ?? this.statusNotifications,
      );
}

/// Обгортка над SharedPreferences: усі ключі та формати зберігання — тут.
class LocalStorage {
  LocalStorage(this._prefs);

  static Future<LocalStorage> create() async => LocalStorage(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  static const _kRememberMe = 'remember_me';
  static const _kLanguage = 'settings.language';
  static const _kDarkTheme = 'settings.dark_theme';
  static const _kNotifications = 'settings.status_notifications';
  static String _kPhone(String uid) => 'profile.$uid.phone';
  static String _kName(String uid) => 'profile.$uid.full_name';

  // ---- «Запам'ятати мене» ----
  bool get rememberMe => _prefs.getBool(_kRememberMe) ?? true;
  Future<void> setRememberMe(bool value) => _prefs.setBool(_kRememberMe, value);

  // ---- Налаштування ----
  AppSettings readSettings() => AppSettings(
        language: AppLanguage.values.asNameMap()[_prefs.getString(_kLanguage)] ?? AppLanguage.en,
        darkTheme: _prefs.getBool(_kDarkTheme) ?? false,
        statusNotifications: _prefs.getBool(_kNotifications) ?? true,
      );

  Future<void> writeSettings(AppSettings s) async {
    await _prefs.setString(_kLanguage, s.language.name);
    await _prefs.setBool(_kDarkTheme, s.darkTheme);
    await _prefs.setBool(_kNotifications, s.statusNotifications);
  }

  // ---- Дані профілю, яких немає у Firebase Auth ----
  String? phone(String uid) => _prefs.getString(_kPhone(uid));
  Future<void> setPhone(String uid, String phone) => _prefs.setString(_kPhone(uid), phone);

  String? fullName(String uid) => _prefs.getString(_kName(uid));
  Future<void> setFullName(String uid, String name) => _prefs.setString(_kName(uid), name);
}
