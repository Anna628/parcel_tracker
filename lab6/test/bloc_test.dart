import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:parcel_tracker_lab6/bloc/parcel_form_blocs.dart';
import 'package:parcel_tracker_lab6/bloc/parcels_bloc.dart';
import 'package:parcel_tracker_lab6/bloc/settings_cubit.dart';
import 'package:parcel_tracker_lab6/models/parcel.dart';
import 'package:parcel_tracker_lab6/services/file_storage_repository.dart';
import 'package:parcel_tracker_lab6/services/local_storage.dart';
import 'package:parcel_tracker_lab6/services/parcels_repository.dart';

/// Чекає стан, що задовольняє умову (з урахуванням поточного стану).
Future<S> until<S>(BlocBase<S> bloc, bool Function(S) test) async =>
    test(bloc.state) ? bloc.state : bloc.stream.firstWhere(test);

/// Сховище файлів без мережі: повертає «посилання» одразу.
class FakeFileStorage implements FileStorageRepository {
  final uploaded = <String>[];
  final deleted = <String>[];

  @override
  Future<String> upload({
    required String localPath,
    required String remotePath,
    void Function(double)? onProgress,
  }) async {
    onProgress?.call(1);
    uploaded.add(remotePath);
    return 'https://storage.test/$remotePath';
  }

  @override
  Future<void> deleteByUrl(String url) async => deleted.add(url);
}

void main() {
  late InMemoryParcelsRepository repo;
  late FakeFileStorage files;

  setUp(() {
    repo = InMemoryParcelsRepository(latency: Duration.zero);
    files = FakeFileStorage();
  });

  test('ParcelsBloc завантажує, фільтрує та сортує посилки', () async {
    final bloc = ParcelsBloc(repository: repo, files: files)..add(const ParcelsSubscriptionRequested());
    await until(bloc, (s) => s.status == ParcelsStatus.success);
    expect(bloc.state.visible.length, 4); // 5 посилок, одна в архіві

    bloc.add(const ParcelsFilterChanged(ParcelFilter.archive));
    await until(bloc, (s) => s.filter == ParcelFilter.archive);
    expect(bloc.state.visible.single.name, 'Sneakers');

    bloc
      ..add(const ParcelsFilterChanged(ParcelFilter.all))
      ..add(const ParcelsSortChanged(ParcelSort.name));
    await until(bloc, (s) => s.sort == ParcelSort.name);
    final titles = bloc.state.visible.map((p) => p.title).toList();
    expect(titles, [...titles]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase())));
    await bloc.close();
  });

  test('CreateParcelBloc і UpdateParcelBloc змінюють дані, ParcelsBloc бачить зміни', () async {
    final list = ParcelsBloc(repository: repo, files: files)..add(const ParcelsSubscriptionRequested());
    await until(list, (s) => s.status == ParcelsStatus.success);

    final create = CreateParcelBloc(repository: repo, files: files, uid: 'u1')
      ..add(
        const CreateParcelSubmitted(
          ParcelDraft(
            name: 'Laptop',
            trackingNumber: '20451111222233',
            carrier: Carrier.novaPoshta,
            photoPath: '/tmp/photo.jpg', // локальний файл із камери
          ),
        ),
      );
    final created = await until(create, (s) => s is ParcelCreateSuccess) as ParcelCreateSuccess;
    await until(list, (s) => s.byId(created.parcel.id) != null);
    // Фото завантажено у Storage в теку посилки, у Firestore — лише посилання.
    expect(files.uploaded.single, 'users/u1/parcels/${created.parcel.id}/photo.jpg');
    expect(created.parcel.photoPath, startsWith('https://'));

    final update = UpdateParcelBloc(repository: repo, files: files, uid: 'u1')
      ..add(
        UpdateParcelSubmitted(
          original: created.parcel,
          draft: const ParcelDraft(
            name: 'Laptop Pro',
            trackingNumber: '20451111222233',
            carrier: Carrier.novaPoshta,
            status: ParcelStatus.delivered,
          ),
        ),
      );
    await until(update, (s) => s is ParcelUpdateSuccess);
    final updated = await until(list, (s) => s.byId(created.parcel.id)?.name == 'Laptop Pro');
    expect(updated.byId(created.parcel.id)!.status, ParcelStatus.delivered);

    list.add(ParcelDeleted(created.parcel.id));
    await until(list, (s) => s.byId(created.parcel.id) == null);
    await Future.wait([list.close(), create.close(), update.close()]);
  });

  test('SettingsCubit зберігає налаштування у SharedPreferences', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = await LocalStorage.create();
    SettingsCubit(storage)
      ..setDarkTheme(true)
      ..setLanguage(AppLanguage.uk);
    await Future<void>.delayed(Duration.zero);

    // Новий екземпляр (наче після перезапуску) читає збережені значення.
    final restored = SettingsCubit(await LocalStorage.create()).state;
    expect(restored.darkTheme, isTrue);
    expect(restored.language, AppLanguage.uk);
  });
}
