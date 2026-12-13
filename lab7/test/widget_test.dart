import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:parcel_tracker_lab7/main.dart';
import 'package:parcel_tracker_lab7/models/user.dart';
import 'package:parcel_tracker_lab7/services/auth_repository.dart';
import 'package:parcel_tracker_lab7/repositories/file_storage_repository.dart';
import 'package:parcel_tracker_lab7/repositories/parcels_repository.dart';
import 'package:parcel_tracker_lab7/repositories/profile_repository.dart';
import 'package:parcel_tracker_lab7/repositories/tracking_repository.dart';
import 'package:parcel_tracker_lab7/models/parcel.dart';
import 'package:parcel_tracker_lab7/state/auth_model.dart';
import 'package:parcel_tracker_lab7/state/settings_model.dart';

/// Підміна Firebase Auth для тестів: вхід через Google одразу «успішний».
class FakeAuthRepository implements AuthRepository {
  final _users = StreamController<AppUser?>.broadcast();
  AppUser? _current;

  void _emit(AppUser? u) {
    _current = u;
    _users.add(u);
  }

  @override
  Stream<AppUser?> get userChanges async* {
    yield _current;
    yield* _users.stream;
  }

  @override
  AppUser? get currentUser => _current;

  @override
  Future<void> signInWithGoogle() async =>
      _emit(const AppUser(uid: 'test', fullName: 'Anna Kovalchuk', email: 'anna.kovalchuk@gmail.com'));

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (password != 'secret1') throw const AuthFailure(AuthError.invalidCredentials);
    _emit(AppUser(uid: 'test', fullName: AppUser.nameFromEmail(email), email: email));
  }

  @override
  Future<void> signOut() async => _emit(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// API перевізника без мережі: відповідає, що номер не знайдено.
class OfflineTrackingRepository implements TrackingRepository {
  @override
  Future<TrackingInfo> track(Carrier carrier, String trackingNumber) async =>
      throw const TrackingException(TrackingReason.notFound);
}

/// Застосунок із репозиторіями в пам'яті замість Firebase.
Future<Widget> buildTestApp() async {
  final auth = AuthModel(FakeAuthRepository());
  final settings = SettingsModel();
  await auth.init();
  await settings.load();
  return ParcelTrackerApp(
    auth: auth,
    settings: settings,
    repositories: AppRepositories(
      parcels: InMemoryParcelsRepository(),
      profiles: InMemoryProfileRepository(),
      files: FakeFileStorageRepository(),
      tracking: OfflineTrackingRepository(),
    ),
  );
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  /// Екран розміром із Pixel 7, як на емуляторі.
  void phoneScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    // Тестовий шрифт Ahem ширший за справжній, тож рядки «переповнюються»
    // лише в тестах; ці попередження ігноруємо, решту помилок — ні.
    final original = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('overflowed')) return;
      original?.call(details);
    };
    addTearDown(() => FlutterError.onError = original);
  }

  testWidgets('login → parcels → profile', (tester) async {
    phoneScreen(tester);
    await tester.pumpWidget(await buildTestApp());
    await tester.pump();
    expect(find.text('Please login to your account'), findsOneWidget);

    await tester.tap(find.text('Continue with Google'));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('My Parcels'), findsOneWidget);
    expect(find.text('Nova Poshta - Books'), findsOneWidget);

    // Чекаємо, поки зникне повідомлення «Вхід виконано» над нижньою навігацією.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('Anna Kovalchuk'), findsOneWidget);
  });

  testWidgets('wrong password shows a readable error and keeps the login screen', (tester) async {
    phoneScreen(tester);
    await tester.pumpWidget(await buildTestApp());
    await tester.pump();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'anna@gmail.com');
    await tester.enterText(fields.at(1), 'wrong-pass');
    await tester.tap(find.text('Login').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Could not sign in. Check your e-mail and password'), findsOneWidget);
    expect(find.text('Please login to your account'), findsOneWidget);
  });

  testWidgets('sign-up form validates name, e-mail and passwords', (tester) async {
    phoneScreen(tester);
    await tester.pumpWidget(await buildTestApp());
    await tester.pump();
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), 'not-an-email');
    await tester.enterText(fields.at(2), 'secret1');
    await tester.enterText(fields.at(3), 'secret2');
    await tester.tap(find.text('Sign Up').last);
    await tester.pump();

    expect(find.text('Enter your name'), findsOneWidget);
    expect(find.text('Enter a valid e-mail'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);
  });
}
