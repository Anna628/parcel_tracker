import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Середовище, у якому працює застосунок.
enum AppEnvironment { dev, prod }

/// Конфігурація середовища (лабораторна №7).
///
/// Значення передаються під час збирання, без редагування коду:
///   flutter run --flavor dev  --dart-define-from-file=env/dev.json
///   flutter run --flavor prod --dart-define-from-file=env/prod.json
///
/// `--flavor` вибирає Android Product Flavor (назва застосунку, versionNameSuffix),
/// а env/*.json — параметри для Dart-коду (String/bool.fromEnvironment).
class AppConfig {
  const AppConfig({
    required this.environment,
    required this.appName,
    required this.enableLogging,
    required this.enableAnalytics,
    required this.showEnvBanner,
    this.flavor,
  });

  /// Конфігурація з параметрів збирання. Якщо env-файл не передали,
  /// середовище визначається за flavor, а за його відсутності — prod.
  factory AppConfig.fromEnvironment() {
    const envName = String.fromEnvironment('APP_ENV');
    final environment = AppEnvironment.values.asNameMap()[envName.isNotEmpty ? envName : appFlavor] ?? AppEnvironment.prod;
    final isDev = environment == AppEnvironment.dev;
    return AppConfig(
      environment: environment,
      flavor: appFlavor,
      appName: const String.fromEnvironment('APP_NAME').isNotEmpty
          ? const String.fromEnvironment('APP_NAME')
          : (isDev ? 'ParcelTrack Dev' : 'ParcelTrack'),
      enableLogging: const bool.hasEnvironment('ENABLE_LOGGING')
          ? const bool.fromEnvironment('ENABLE_LOGGING')
          : isDev,
      enableAnalytics: const bool.hasEnvironment('ENABLE_ANALYTICS')
          ? const bool.fromEnvironment('ENABLE_ANALYTICS')
          : !isDev,
      showEnvBanner: const bool.hasEnvironment('SHOW_ENV_BANNER')
          ? const bool.fromEnvironment('SHOW_ENV_BANNER')
          : isDev,
    );
  }

  final AppEnvironment environment;

  /// Android flavor, з яким зібрано застосунок (null — без --flavor, наприклад у тестах).
  final String? flavor;
  final String appName;

  /// Докладний журнал змін моделей стану (ChangeNotifier) у консолі.
  final bool enableLogging;

  /// Firebase Analytics і Crashlytics (у dev вимкнено, щоб не засмічувати статистику).
  final bool enableAnalytics;

  /// Стрічка «DEV» у куті екрана.
  final bool showEnvBanner;

  bool get isDev => environment == AppEnvironment.dev;

  /// Наприклад «dev (flavor: dev)» — показується в профілі.
  String get label => '${environment.name}${flavor == null ? '' : ' (flavor: $flavor)'}';

  @override
  String toString() =>
      'AppConfig(env: ${environment.name}, flavor: $flavor, name: $appName, '
      'logging: $enableLogging, analytics: $enableAnalytics, banner: $showEnvBanner)';
}

/// Журнал змін стану для dev-середовища: щоразу, коли модель Provider
/// викликає notifyListeners(), у консоль виводиться її назва та короткий опис.
T logStateChanges<T extends ChangeNotifier>(T model, {required bool enabled, String Function(T)? describe}) {
  if (enabled) {
    model.addListener(() {
      final details = describe == null ? '' : ': ${describe(model)}';
      debugPrint('[${model.runtimeType}] changed$details');
    });
  }
  return model;
}
