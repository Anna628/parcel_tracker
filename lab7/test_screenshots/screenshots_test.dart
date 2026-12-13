// Генерує скриншоти екранів для звіту (лабораторна №7): ті самі екрани в конфігураціях dev і prod.
// Запуск:  flutter test test_screenshots/screenshots_test.dart
// Результат: папка screenshots/ у корені проєкту.
//
// Використовуються ті самі менеджери стану (Provider), що й у застосунку,
// але з репозиторіями в пам'яті замість Firebase.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:parcel_tracker_lab7/config/app_config.dart';
import 'package:parcel_tracker_lab7/main.dart';
import 'package:parcel_tracker_lab7/screens/profile_screen.dart';
import 'package:parcel_tracker_lab7/models/parcel.dart';
import 'package:parcel_tracker_lab7/models/user.dart';
import 'package:parcel_tracker_lab7/repositories/file_storage_repository.dart';
import 'package:parcel_tracker_lab7/repositories/parcels_repository.dart';
import 'package:parcel_tracker_lab7/repositories/profile_repository.dart';
import 'package:parcel_tracker_lab7/repositories/tracking_repository.dart';
import 'package:parcel_tracker_lab7/services/auth_repository.dart';
import 'package:parcel_tracker_lab7/state/auth_model.dart';
import 'package:parcel_tracker_lab7/state/settings_model.dart';

class _FakeAuth implements AuthRepository {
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
      _emit(const AppUser(uid: 'demo', fullName: 'Anna Lukianenko', email: 'anna.demo@gmail.com'));

  @override
  Future<void> signOut() async => _emit(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DemoTracking implements TrackingRepository {
  @override
  Future<TrackingInfo> track(Carrier carrier, String trackingNumber) async =>
      throw const TrackingException(TrackingReason.notFound);
}

const _sdkFonts = 'D:/flutter/bin/cache/artifacts/material_fonts';

Future<void> _loadFonts() async {
  Future<ByteData> read(String name) async => ByteData.sublistView(await File('$_sdkFonts/$name').readAsBytes());
  // Roboto (з кирилицею) підставляємо замість Inter з google_fonts.
  for (final family in ['Inter_regular', 'Inter', 'Roboto']) {
    final loader = FontLoader(family);
    for (final f in ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf', 'roboto-black.ttf']) {
      loader.addFont(read(f));
    }
    await loader.load();
  }
  final icons = FontLoader('MaterialIcons')..addFont(read('materialicons-regular.otf'));
  await icons.load();
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  final boundaryKey = GlobalKey();
  final outDir = Directory('screenshots')..createSync(recursive: true);

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await _loadFonts();
  });

  Future<void> shot(WidgetTester tester, String name) async {
    await settle(tester);
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await settle(tester);
    await tester.pump();
    final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    File('${outDir.path}/$name.png').writeAsBytesSync(bytes!);
  }

  AppConfig config(AppEnvironment env) => AppConfig(
        environment: env,
        flavor: env.name,
        appName: env == AppEnvironment.dev ? 'ParcelTrack Dev' : 'ParcelTrack',
        enableLogging: env == AppEnvironment.dev,
        enableAnalytics: env == AppEnvironment.prod,
        showEnvBanner: env == AppEnvironment.dev,
      );

  // Лабораторна №7: ті самі екрани в конфігураціях dev і prod.
  for (final env in AppEnvironment.values) {
    testWidgets('screenshots ${env.name}', (tester) async {
      tester.view.physicalSize = const Size(412 * 2.625, 892 * 2.625);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      final original = FlutterError.onError;
      FlutterError.onError = (d) {
        final text = d.exceptionAsString();
        if (text.contains('overflowed') || text.contains('google_fonts') || text.contains('GoogleFonts')) return;
        original?.call(d);
      };
      addTearDown(() => FlutterError.onError = original);

      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      final auth = AuthModel(_FakeAuth());
      final settings = SettingsModel();
      await tester.runAsync(() async {
        await auth.init();
        await settings.load();
      });
      await tester.pumpWidget(RepaintBoundary(
        key: boundaryKey,
        child: ParcelTrackerApp(
          config: config(env),
          auth: auth,
          settings: settings,
          repositories: AppRepositories(
            parcels: InMemoryParcelsRepository(),
            profiles: InMemoryProfileRepository(),
            files: FakeFileStorageRepository(),
            tracking: _DemoTracking(),
          ),
        ),
      ));
      await settle(tester);

      await shot(tester, '${env.name}_1_login');
      await tester.tap(find.text('Continue with Google'));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await shot(tester, '${env.name}_2_parcels');
      await shot(tester, '${env.name}_2_parcels'); // повторно: логотипи вже декодовано
      await tester.tap(find.text('Profile').last);
      await settle(tester);
      final scroll = find.descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable)).first;
      await tester.drag(scroll, const Offset(0, -460));
      await shot(tester, '${env.name}_3_profile');
    });
  }
}
