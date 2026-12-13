// Перевірка конфігурацій середовищ:
//   flutter test test/app_config_test.dart --dart-define-from-file=env/dev.json
//   flutter test test/app_config_test.dart --dart-define-from-file=env/prod.json
import 'package:flutter_test/flutter_test.dart';

import 'package:parcel_tracker_lab7/config/app_config.dart';

void main() {
  test('конфігурація узгоджена з обраним середовищем', () {
    final config = AppConfig.fromEnvironment();
    if (config.isDev) {
      expect(config.appName, 'ParcelTrack Dev');
      expect(config.enableAnalytics, isFalse, reason: 'у dev аналітику вимкнено');
      expect(config.enableLogging, isTrue);
      expect(config.showEnvBanner, isTrue);
    } else {
      expect(config.environment, AppEnvironment.prod);
      expect(config.appName, 'ParcelTrack');
      expect(config.enableAnalytics, isTrue);
      expect(config.showEnvBanner, isFalse);
    }
  });

  test('без параметрів збирання — prod (безпечне значення за замовчуванням)', () {
    const passed = String.fromEnvironment('APP_ENV');
    if (passed.isNotEmpty) return; // запуск з env-файлом перевіряє перший тест
    expect(AppConfig.fromEnvironment().environment, AppEnvironment.prod);
  });
}
