import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/widgets.dart';

/// true після Firebase.initializeApp(); у тестах лишається false, і події не надсилаються.
bool monitoringEnabled = false;

/// Події Firebase Analytics, які застосунок реєструє сам.
class Analytics {
  Analytics._();

  static FirebaseAnalytics get _fa => FirebaseAnalytics.instance;

  /// Відстеження переходів між екранами (screen_view) для Navigator.
  static NavigatorObserver observer() =>
      monitoringEnabled ? FirebaseAnalyticsObserver(analytics: _fa) : NavigatorObserver();

  static Future<void> _run(Future<void> Function() f) async {
    if (monitoringEnabled) await f();
  }

  static Future<void> login(String method) => _run(() => _fa.logLogin(loginMethod: method));
  static Future<void> signUp(String method) => _run(() => _fa.logSignUp(signUpMethod: method));

  static Future<void> parcelAdded(String carrier) =>
      _run(() => _fa.logEvent(name: 'parcel_added', parameters: {'carrier': carrier}));

  static Future<void> passwordChanged() => _run(() => _fa.logEvent(name: 'password_changed'));
  static Future<void> photoChanged(String source) =>
      _run(() => _fa.logEvent(name: 'profile_photo_changed', parameters: {'source': source}));

  static Future<void> setUser(String? uid) => _run(() => _fa.setUserId(id: uid));
}

/// Firebase Crashlytics: прив'язка звітів до користувача та тестові помилки.
class CrashReporter {
  CrashReporter._();

  static FirebaseCrashlytics get _c => FirebaseCrashlytics.instance;

  static Future<void> setUser(String? uid) async {
    if (monitoringEnabled) await _c.setUserIdentifier(uid ?? '');
  }

  /// Нефатальна помилка — з'являється у звіті без падіння застосунку.
  static Future<void> recordTestError() => _c.recordError(
        StateError('Test non-fatal error from ParcelTrack'),
        StackTrace.current,
        reason: 'Тестова помилка з екрана профілю',
        fatal: false,
      );

  /// Фатальна помилка — застосунок закривається, звіт надсилається при наступному запуску.
  static void testCrash() => _c.crash();
}
