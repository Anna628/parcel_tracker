import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'bloc/auth_bloc.dart';
import 'bloc/parcels_bloc.dart';
import 'bloc/profile_bloc.dart';
import 'bloc/settings_cubit.dart';
import 'config/app_config.dart';
import 'firebase_options.dart';
import 'l10n/strings.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/auth_repository.dart';
import 'services/device_stubs.dart';
import 'services/file_storage_repository.dart';
import 'services/firestore_parcels_repository.dart';
import 'services/firestore_profile_repository.dart';
import 'services/local_storage.dart';
import 'services/media_picker.dart';
import 'services/monitoring.dart';
import 'services/parcels_repository.dart';
import 'services/profile_repository.dart';
import 'theme/app_palette.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Лабораторна №7: параметри середовища (dev / prod) з --flavor і --dart-define-from-file.
  final config = AppConfig.fromEnvironment();
  if (config.enableLogging) {
    Bloc.observer = const LoggingBlocObserver();
    debugPrint('Starting $config');
  }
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

  final storage = await LocalStorage.create();
  final auth = AuthRepository();
  final files = FirebaseFileStorageRepository();
  runApp(
    ParcelTrackerApp(
      config: config,
      storage: storage,
      auth: auth,
      // Лабораторна №6: дані — у Cloud Firestore, файли — у Cloud Storage for Firebase.
      parcels: FirestoreParcelsRepository(),
      profile: FirestoreProfileRepository(auth: auth, files: files),
      files: files,
    ),
  );
}

/// Корінь застосунку: репозиторії (RepositoryProvider) та глобальні BLoC-и (BlocProvider).
class ParcelTrackerApp extends StatelessWidget {
  const ParcelTrackerApp({
    super.key,
    this.config,
    required this.storage,
    required this.auth,
    required this.parcels,
    required this.profile,
    required this.files,
    this.phone,
    this.mediaPicker,
  });

  /// null — визначити з параметрів збирання (у тестах — prod за замовчуванням).
  final AppConfig? config;
  final LocalStorage storage;
  final AuthRepository auth;
  final ParcelsRepository parcels;
  final ProfileRepository profile;
  final FileStorageRepository files;
  final PhoneApi? phone;
  final MediaPicker? mediaPicker;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: config ?? AppConfig.fromEnvironment()),
        RepositoryProvider.value(value: storage),
        RepositoryProvider.value(value: auth),
        RepositoryProvider.value(value: parcels),
        RepositoryProvider.value(value: profile),
        RepositoryProvider.value(value: files),
        RepositoryProvider(create: (_) => phone ?? PhoneApi()),
        RepositoryProvider(create: (_) => mediaPicker ?? MediaPicker()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => SettingsCubit(storage)),
          BlocProvider(
            create: (_) => AuthBloc(auth: auth, storage: storage)..add(const AuthStarted()),
          ),
          BlocProvider(create: (_) => ProfileBloc(profile)),
          BlocProvider(
            create: (_) => ParcelsBloc(repository: parcels, files: files),
          ),
        ],
        child: const _SessionListener(child: _AppView()),
      ),
    );
  }
}

/// Після входу завантажує профіль і посилки, після виходу — очищає їх.
class _SessionListener extends StatelessWidget {
  const _SessionListener({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (prev, next) => prev.user?.uid != next.user?.uid,
      listener: (context, state) {
        if (state is Authenticated) {
          context.read<ProfileBloc>().add(ProfileRequested(state.user));
          context.read<ParcelsBloc>().add(const ParcelsSubscriptionRequested());
        } else {
          context.read<ProfileBloc>().add(const ProfileCleared());
          context.read<ParcelsBloc>().add(const ParcelsCleared());
        }
      },
      child: child,
    );
  }
}

class _AppView extends StatefulWidget {
  const _AppView();

  @override
  State<_AppView> createState() => _AppViewState();
}

class _AppViewState extends State<_AppView> {
  final _analyticsObserver = Analytics.observer();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state;
    final config = context.read<AppConfig>();
    return MaterialApp(
      title: config.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.darkTheme ? ThemeMode.dark : ThemeMode.light,
      // Firebase Analytics фіксує переходи між екранами (screen_view).
      navigatorObservers: [_analyticsObserver],
      // Без «розтягування» вмісту на Android, коли тягнеш пальцем за край.
      scrollBehavior: const MaterialScrollBehavior().copyWith(overscroll: false),
      // Дотик поза полем ховає клавіатуру.
      builder: (context, child) {
        Widget app = LanguageScope(
          language: settings.language,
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
      home: BlocBuilder<AuthBloc, AuthState>(
        buildWhen: (prev, next) => prev.runtimeType != next.runtimeType,
        builder: (context, state) => switch (state) {
          AuthUnknown() => const _Splash(),
          Unauthenticated() => const LoginScreen(),
          Authenticated() => const HomeShell(),
        },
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
