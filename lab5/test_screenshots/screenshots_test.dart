// Генерує скриншоти екранів для звіту (лабораторна №5).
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

import 'package:parcel_tracker_lab5/main.dart';
import 'package:parcel_tracker_lab5/models/user.dart';
import 'package:parcel_tracker_lab5/services/auth_repository.dart';
import 'package:parcel_tracker_lab5/services/local_storage.dart';
import 'package:parcel_tracker_lab5/services/parcels_repository.dart';
import 'package:parcel_tracker_lab5/services/profile_repository.dart';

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
      // Дочекатися декодування зображень-асетів.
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

  testWidgets('screenshots', (tester) async {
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
    await tester.pumpWidget(RepaintBoundary(
      key: boundaryKey,
      child: ParcelTrackerApp(
        storage: storage,
        auth: auth,
        parcels: InMemoryParcelsRepository(latency: const Duration(milliseconds: 10)),
        profile: LocalProfileRepository(auth: auth, storage: storage),
      ),
    ));
    await tester.pump();

    Future<void> back() async {
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await settle(tester);
    }

    // 1. Вхід і реєстрація
    await shot(tester, '01_login');
    await tester.tap(find.text('Sign up'));
    await shot(tester, '02_sign_up');
    await back();

    // 2. Головний екран — список посилок
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await shot(tester, '03_parcels_all');
    await tester.tap(find.text('In transit').first);
    await shot(tester, '04_parcels_in_transit');
    await tester.tap(find.text('Archive'));
    await shot(tester, '05_parcels_archive');
    await tester.tap(find.text('All').first);
    await tester.tap(find.text('Newest first'));
    await shot(tester, '06_sort_sheet');
    await tester.tap(find.text('By name'));
    await shot(tester, '07_parcels_sorted_by_name');
    await tester.enterText(find.byType(TextField).first, '2045');
    await shot(tester, '08_parcels_search');
    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle();

    // 3. Перегляд, редагування, створення посилки
    await tester.tap(find.text('Nova Poshta - Books'));
    await shot(tester, '09_parcel_details');
    await tester.tap(find.byIcon(Icons.edit_rounded));
    await shot(tester, '10_parcel_edit');
    await back();
    await back();
    await tester.tap(find.byIcon(Icons.add_rounded));
    await shot(tester, '11_parcel_create');
    await back();

    // 4. Профіль і пов'язані екрани
    await tester.tap(find.text('Profile').last);
    await shot(tester, '12_profile');
    await tester.tap(find.text('Edit profile'));
    await shot(tester, '13_profile_edit');
    await back();
    await tester.tap(find.text('Change phone number'));
    await shot(tester, '14_phone_number');
    await back();
    await tester.tap(find.text('Change password'));
    await shot(tester, '15_change_password');
    await back();
    await tester.tap(find.textContaining('Interface language'));
    await shot(tester, '16_language_dialog');
    await tester.tap(find.text('Українська'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Темна тема'));
    await shot(tester, '17_profile_uk_dark');
    await tester.tap(find.text('Посилки').last);
    await shot(tester, '18_parcels_uk_dark');
  });
}
