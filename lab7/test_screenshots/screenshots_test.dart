// Скриншоти для звіту (лабораторна №7): ті самі екрани в конфігураціях dev і prod.
// Запуск:  flutter test test_screenshots/screenshots_test.dart
// Результат: папка screenshots/ у корені проєкту.
//
// Використовуються ті самі BLoC-и та InMemoryParcelsRepository, що й у застосунку;
// замість Firebase Auth — фейковий репозиторій (вхід без мережі).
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
import 'package:parcel_tracker_lab7/services/file_storage_repository.dart';
import 'package:parcel_tracker_lab7/models/user.dart';
import 'package:parcel_tracker_lab7/screens/profile_screen.dart';
import 'package:parcel_tracker_lab7/services/auth_repository.dart';
import 'package:parcel_tracker_lab7/services/local_storage.dart';
import 'package:parcel_tracker_lab7/services/parcels_repository.dart';
import 'package:parcel_tracker_lab7/services/profile_repository.dart';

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
  Future<void> updateDisplayName(String name) async {}

  @override
  Future<void> signOut() async => _emit(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _sdkFonts = 'D:/flutter/bin/cache/artifacts/material_fonts';

Future<void> _loadFonts() async {
  Future<ByteData> read(String name) async =>
      ByteData.sublistView(await File('$_sdkFonts/$name').readAsBytes());
  // Roboto (з кирилицею) підставляємо замість Inter / Manrope з google_fonts.
  for (final family in ['Inter_regular', 'Manrope_regular', 'Roboto', 'Inter']) {
    final loader = FontLoader(family);
    for (final f in ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf', 'roboto-black.ttf']) {
      loader.addFont(read(f));
    }
    await loader.load();
  }
  final icons = FontLoader('MaterialIcons')..addFont(read('materialicons-regular.otf'));
  await icons.load();
}

/// Як pumpAndSettle, але не зависає на нескінченній анімації (крапка статусу).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

class _NoFiles implements FileStorageRepository {
  @override
  Future<String> upload({required String localPath, required String remotePath, void Function(double)? onProgress}) async =>
      localPath;

  @override
  Future<void> deleteByUrl(String url) async {}
}

AppConfig _config(AppEnvironment env) => AppConfig(
  environment: env,
  flavor: env.name,
  appName: env == AppEnvironment.dev ? 'ParcelTrack Dev' : 'ParcelTrack',
  enableLogging: env == AppEnvironment.dev,
  enableAnalytics: env == AppEnvironment.prod,
  showEnvBanner: env == AppEnvironment.dev,
);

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
    });
    await tester.pump();
    final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });
    File('${outDir.path}/$name.png').writeAsBytesSync(bytes!);
  }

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

      SharedPreferences.setMockInitialValues({});
      final storage = await LocalStorage.create();
      final auth = _FakeAuth();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: ParcelTrackerApp(
            config: _config(env),
            storage: storage,
            auth: auth,
            parcels: InMemoryParcelsRepository(latency: const Duration(milliseconds: 10)),
            profile: LocalProfileRepository(auth: auth, storage: storage),
            files: _NoFiles(),
          ),
        ),
      );
      await tester.pump();
      await shot(tester, '${env.name}_1_login');

      await tester.tap(find.text('Continue with Google'));
      for (var i = 0; i < 50; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await shot(tester, '${env.name}_2_parcels');

      await tester.tap(find.text('Profile').last);
      await settle(tester);
      final profileScroll = find.descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable)).first;
      await tester.drag(profileScroll, const Offset(0, -420));
      await shot(tester, '${env.name}_3_profile');
    });
  }
}
