import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'firebase_options.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/auth_repository.dart';
import 'services/monitoring.dart';
import 'state/app_state.dart';
import 'theme/app_palette.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  monitoringEnabled = true;

  // Усі необроблені помилки Flutter і Dart потрапляють у Firebase Crashlytics.
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final state = AppState(auth: AuthRepository());
  await state.init();
  runApp(ParcelTrackerApp(state: state));
}

class ParcelTrackerApp extends StatefulWidget {
  const ParcelTrackerApp({super.key, required this.state});

  final AppState state;

  @override
  State<ParcelTrackerApp> createState() => _ParcelTrackerAppState();
}

class _ParcelTrackerAppState extends State<ParcelTrackerApp> {
  final _analyticsObserver = Analytics.observer();

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          title: 'Parcel Tracker',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: state.darkTheme ? ThemeMode.dark : ThemeMode.light,
          // Firebase Analytics фіксує переходи між екранами (screen_view).
          navigatorObservers: [_analyticsObserver],
          // Без «розтягування» вмісту на Android, коли тягнеш пальцем за край.
          scrollBehavior: const MaterialScrollBehavior().copyWith(overscroll: false),
          // Дотик поза полем ховає клавіатуру.
          builder: (context, child) => GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            child: child,
          ),
          // Поки Firebase відновлює сеанс — заставка; далі вхід або головна.
          home: !state.authReady
              ? const _Splash()
              : state.user == null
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
