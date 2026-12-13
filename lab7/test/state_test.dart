import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:parcel_tracker_lab7/models/parcel.dart';
import 'package:parcel_tracker_lab7/models/user.dart';
import 'package:parcel_tracker_lab7/repositories/file_storage_repository.dart';
import 'package:parcel_tracker_lab7/repositories/parcels_repository.dart';
import 'package:parcel_tracker_lab7/repositories/profile_repository.dart';
import 'package:parcel_tracker_lab7/repositories/tracking_repository.dart';
import 'package:parcel_tracker_lab7/services/auth_repository.dart';
import 'package:parcel_tracker_lab7/state/auth_model.dart';
import 'package:parcel_tracker_lab7/state/parcel_editor_model.dart';
import 'package:parcel_tracker_lab7/state/parcels_model.dart';
import 'package:parcel_tracker_lab7/state/profile_model.dart';
import 'package:parcel_tracker_lab7/state/settings_model.dart';

/// Авторизація, де користувач уже увійшов.
class _SignedInAuth implements AuthRepository {
  static const user = AppUser(uid: 'u1', fullName: 'Anna Kovalchuk', email: 'anna@gmail.com');

  @override
  Stream<AppUser?> get userChanges => Stream.value(user);

  @override
  AppUser? get currentUser => user;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTracking implements TrackingRepository {
  @override
  Future<TrackingInfo> track(Carrier carrier, String trackingNumber) async {
    if (carrier != Carrier.novaPoshta) throw const TrackingException(TrackingReason.unsupported);
    return TrackingInfo(
      status: ParcelStatus.readyForPickup,
      from: 'Kyiv',
      to: 'Lviv',
      estimatedDelivery: DateTime(2026, 12, 20),
    );
  }
}

Future<AuthModel> _signedIn() async {
  final auth = AuthModel(_SignedInAuth());
  await auth.init();
  await pumpEventQueue();
  return auth;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('ParcelsModel', () {
    late ParcelsModel model;

    setUp(() async {
      model = ParcelsModel(
        auth: await _signedIn(),
        repository: InMemoryParcelsRepository(),
        storage: FakeFileStorageRepository(),
        tracking: _FakeTracking(),
      );
      await pumpEventQueue();
    });

    test('loads the list from the repository', () {
      expect(model.loading, isFalse);
      expect(model.parcels.map((p) => p.name), containsAll(['Books', 'Sneakers']));
    });

    test('create → update → archive → delete', () async {
      final created = await model.create(
        name: 'Gift',
        trackingNumber: '20450099999999',
        carrier: Carrier.novaPoshta,
      );
      await pumpEventQueue();
      // Статус і маршрут прийшли з API перевізника.
      expect(model.byId(created.id)?.status, ParcelStatus.readyForPickup);
      expect(model.byId(created.id)?.from, 'Kyiv');

      await model.update(created.copyWith(name: 'Birthday gift'));
      await pumpEventQueue();
      expect(model.byId(created.id)?.name, 'Birthday gift');

      await model.setArchived(model.byId(created.id)!, true);
      await pumpEventQueue();
      expect(model.byId(created.id)?.archived, isTrue);

      await model.delete(model.byId(created.id)!);
      await pumpEventQueue();
      expect(model.byId(created.id), isNull);
    });

    test('unsupported carrier keeps the parcel as accepted', () async {
      final created = await model.create(name: '', trackingNumber: 'JD0141592653', carrier: Carrier.dhl);
      expect(created.status, ParcelStatus.accepted);
    });
  });

  test('ParcelEditorModel goes saving → success', () async {
    final parcels = ParcelsModel(
      auth: await _signedIn(),
      repository: InMemoryParcelsRepository(),
      storage: FakeFileStorageRepository(),
      tracking: _FakeTracking(),
    );
    final editor = ParcelEditorModel(parcels);
    final seen = <EditorStatus>[];
    editor.addListener(() => seen.add(editor.status));

    await editor.save(name: 'Shoes', trackingNumber: '20451234567890', carrier: Carrier.novaPoshta);

    expect(seen, [EditorStatus.saving, EditorStatus.success]);
  });

  test('ProfileModel saves phone and name to the repository', () async {
    final repo = InMemoryProfileRepository();
    final profile = ProfileModel(
      auth: await _signedIn(),
      repository: repo,
      storage: FakeFileStorageRepository(),
    );
    await pumpEventQueue();

    await profile.updatePhone('+380 67 000 00 00');
    await profile.updateName('Anna K.');

    expect(profile.user?.phone, '+380 67 000 00 00');
    expect(profile.user?.fullName, 'Anna K.');
    expect((await repo.getProfile('u1'))?.phone, '+380 67 000 00 00');
  });

  test('SettingsModel keeps values in SharedPreferences', () async {
    final first = SettingsModel();
    await first.load();
    await first.setDarkTheme(true);
    await first.setLanguage(AppLanguage.uk);

    final second = SettingsModel();
    await second.load();
    expect(second.darkTheme, isTrue);
    expect(second.language, AppLanguage.uk);
  });

  test('Nova Poshta status codes map to app statuses', () {
    expect(NovaPoshtaTrackingRepository.statusFromCode(1), ParcelStatus.accepted);
    expect(NovaPoshtaTrackingRepository.statusFromCode(5), ParcelStatus.inTransit);
    expect(NovaPoshtaTrackingRepository.statusFromCode(7), ParcelStatus.readyForPickup);
    expect(NovaPoshtaTrackingRepository.statusFromCode(9), ParcelStatus.delivered);
    expect(NovaPoshtaTrackingRepository.statusFromCode(3), isNull);
  });
}
