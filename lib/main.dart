import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(ParcelTrackerApp(state: AppState()));
}

class ParcelTrackerApp extends StatelessWidget {
  const ParcelTrackerApp({super.key, required this.state});

  final AppState state;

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
          // Без «розтягування» вмісту на Android, коли тягнеш пальцем за край.
          scrollBehavior: const MaterialScrollBehavior().copyWith(overscroll: false),
          // Дотик поза полем ховає клавіатуру.
          builder: (context, child) => GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            child: child,
          ),
          home: state.user == null ? const LoginScreen() : const HomeShell(),
        ),
      ),
    );
  }
}
