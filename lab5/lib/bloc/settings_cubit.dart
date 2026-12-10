import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/local_storage.dart';

/// Налаштування застосунку (мова, тема, сповіщення).
/// Стан читається з SharedPreferences під час запуску і записується після кожної зміни.
class SettingsCubit extends Cubit<AppSettings> {
  SettingsCubit(this._storage) : super(_storage.readSettings());

  final LocalStorage _storage;

  void setLanguage(AppLanguage value) => _save(state.copyWith(language: value));

  void setDarkTheme(bool value) => _save(state.copyWith(darkTheme: value));

  void setStatusNotifications(bool value) => _save(state.copyWith(statusNotifications: value));

  void _save(AppSettings next) {
    emit(next);
    _storage.writeSettings(next);
  }
}
