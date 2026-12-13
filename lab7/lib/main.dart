import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'config/app_config.dart';
import 'firebase_options.dart';
import 'repositories/file_storage_repository.dart';
import 'repositories/parcels_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/tracking_repository.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/api_stubs.dart';
import 'services/auth_repository.dart';
import 'services/monitoring.dart';
import 'state/auth_model.dart';
import 'state/parcels_model.dart';
import 'state/profile_model.dart';
import 'state/settings_model.dart';
import 'theme/app_palette.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Лабораторна №7: параметри середовища (dev / prod) з --flavor і --dart-define-from-file.
  final config = AppConfig.fromEnvironment();
  if (config.enableLogging) debugPrint('Starting $config');
  // У dev аналітика та звіти про збої не надсилаються.
  monitoringEnabled = config.enableAnalytics;
  await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(config.enableAnalytics);

  // Усі необроблені помилки Flutter і Dart потрапляють у Firebase Crashlytics.
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final auth = logStateChanges(
    AuthModel(AuthRepository()),
    enabled: config.enableLogging,
    describe: (m) => 'ready=${m.ready}, user=${m.user?.uid}',
  );
  final settings = logStateChanges(
    SettingsModel(),
    enabled: config.enableLogging,
    describe: (m) => 'language=${m.language.name}, darkTheme=${m.darkTheme}',
  );
  await Future.wait([auth.init(), settings.load()]);

  runApp(ParcelTrackerApp(
    config: config,
    auth: auth,
    settings: settings,
    repositories: AppRepositories(
      parcels: FirestoreParcelsRepository(),
      profiles: FirestoreProfileRepository(),
      files: FirebaseFileStorageRepository(),
      tracking: NovaPoshtaTrackingRepository(),
    ),
  ));
}

/// Усі джерела даних в одному місці — у тестах їх підміняють на версії в пам'яті.
class AppRepositories {
  const AppRepositories({
    required this.parcels,
    required this.profiles,
    required this.files,
    required this.tracking,
  });

  final ParcelsRepository parcels;
  final ProfileRepository profiles;
  final FileStorageRepository files;
  final TrackingRepository tracking;
}

class ParcelTrackerApp extends StatefulWidget {
  const ParcelTrackerApp({
    super.key,
    this.config,
    required this.auth,
    required this.settings,
    required this.repositories,
  });

  /// null — визначити з параметрів збирання (у тестах — prod за замовчуванням).
  final AppConfig? config;
  final AuthModel auth;
  final SettingsModel settings;
  final AppRepositories repositories;

  @override
  State<ParcelTrackerApp> createState() => _ParcelTrackerAppState();
}

class _ParcelTrackerAppState extends State<ParcelTrackerApp> {
  final _analyticsObserver = Analytics.observer();

  @override
  Widget build(BuildContext context) {
    final repos = widget.repositories;
    final config = widget.config ?? AppConfig.fromEnvironment();
    // Provider: моделі стану створюються над MaterialApp, тож доступні на всіх екранах.
    return MultiProvider(
      providers: [
        Provider<AppConfig>.value(value: config),
        // Репозиторії (впровадження залежностей).
        Provider<ParcelsRepository>.value(value: repos.parcels),
        Provider<ProfileRepository>.value(value: repos.profiles),
        Provider<FileStorageRepository>.value(value: repos.files),
        Provider<TrackingRepository>.value(value: repos.tracking),
        Provider<PhoneApi>(create: (_) => PhoneApi()),
        // Менеджери стану.
        ChangeNotifierProvider<AuthModel>.value(value: widget.auth),
        ChangeNotifierProvider<SettingsModel>.value(value: widget.settings),
        ChangeNotifierProvider<ProfileModel>(
          create: (context) => logStateChanges(
            ProfileModel(
              auth: context.read<AuthModel>(),
              repository: context.read<ProfileRepository>(),
              storage: context.read<FileStorageRepository>(),
            ),
            enabled: config.enableLogging,
          ),
        ),
        ChangeNotifierProvider<ParcelsModel>(
          lazy: false,
          create: (context) => logStateChanges(
            ParcelsModel(
              auth: context.read<AuthModel>(),
              repository: context.read<ParcelsRepository>(),
              storage: context.read<FileStorageRepository>(),
              tracking: context.read<TrackingRepository>(),
            ),
            enabled: config.enableLogging,
            describe: (m) => 'parcels=${m.parcels.length}, loading=${m.loading}',
          ),
        ),
      ],
      child: Consumer2<AuthModel, SettingsModel>(
        builder: (context, auth, settings, _) => MaterialApp(
          title: config.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: settings.darkTheme ? ThemeMode.dark : ThemeMode.light,
          // Firebase Analytics фіксує переходи між екранами (screen_view).
          navigatorObservers: [_analyticsObserver],
          // Без «розтягування» вмісту на Android, коли тягнеш пальцем за край.
          scrollBehavior: const MaterialScrollBehavior().copyWith(overscroll: false),
          builder: (context, child) {
            Widget app = LanguageScope(
              language: settings.language,
              // Дотик поза полем ховає клавіатуру.
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: child,
              ),
            );
            // Dev-збірку видно одразу: стрічка «DEV» у правому верхньому куті.
            if (config.showEnvBanner) {
              app = Banner(
                message: config.environment.name.toUpperCase(),
                location: BannerLocation.topEnd,
                color: const Color(0xFFE65100),
                textStyle: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'Roboto',
                  fontSize: 10.2,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
                child: app,
              );
            }
            return app;
          },
          // Поки Firebase відновлює сеанс — заставка; далі вхід або головна.
          home: !auth.ready
              ? const _Splash()
              : auth.user == null
                  ? const LoginScreen()
                  : const HomeShell(),
        ),
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppPalette.green)),
      );
}
