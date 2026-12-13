import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage { en, uk }

/// Налаштування застосунку (app state, що зберігається між сеансами):
/// мова, тема, сповіщення. Зберігаються локально у SharedPreferences.
class SettingsModel extends ChangeNotifier {
  SettingsModel({this._prefs});

  SharedPreferences? _prefs;

  static const _languageKey = 'settings_language';
  static const _darkThemeKey = 'settings_dark_theme';
  static const _notificationsKey = 'settings_status_notifications';

  AppLanguage language = AppLanguage.en;
  bool darkTheme = false;
  bool statusNotifications = true;

  /// Зчитує збережені значення; якщо їх немає — лишаються значення за замовчуванням.
  Future<void> load() async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    language = AppLanguage.values.asNameMap()[prefs.getString(_languageKey)] ?? AppLanguage.en;
    darkTheme = prefs.getBool(_darkThemeKey) ?? false;
    statusNotifications = prefs.getBool(_notificationsKey) ?? true;
    notifyListeners();
  }

  Future<SharedPreferences> get _store async => _prefs ??= await SharedPreferences.getInstance();

  Future<void> setLanguage(AppLanguage value) async {
    language = value;
    notifyListeners();
    await (await _store).setString(_languageKey, value.name);
  }

  Future<void> setDarkTheme(bool value) async {
    darkTheme = value;
    notifyListeners();
    await (await _store).setBool(_darkThemeKey, value);
  }

  Future<void> setStatusNotifications(bool value) async {
    // TODO(backend): реєстрація FCM-токена потребує Cloud Functions.
    statusNotifications = value;
    notifyListeners();
    await (await _store).setBool(_notificationsKey, value);
  }
}

/// Передає поточну мову вниз по дереву, щоб S.of(context) можна було
/// викликати будь-де — і в build, і в обробниках подій.
class LanguageScope extends InheritedWidget {
  const LanguageScope({super.key, required this.language, required super.child});

  final AppLanguage language;

  static AppLanguage of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LanguageScope>()?.language ?? AppLanguage.en;

  @override
  bool updateShouldNotify(LanguageScope oldWidget) => language != oldWidget.language;
}
