import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:parcel_tracker_lab5/bloc/parcel_form_blocs.dart';
import 'package:parcel_tracker_lab5/bloc/parcels_bloc.dart';
import 'package:parcel_tracker_lab5/bloc/settings_cubit.dart';
import 'package:parcel_tracker_lab5/models/parcel.dart';
import 'package:parcel_tracker_lab5/services/local_storage.dart';
import 'package:parcel_tracker_lab5/services/parcels_repository.dart';

/// Чекає стан, що задовольняє умову (з урахуванням поточного стану).
Future<S> until<S>(BlocBase<S> bloc, bool Function(S) test) async =>
    test(bloc.state) ? bloc.state : bloc.stream.firstWhere(test);

void main() {
  late InMemoryParcelsRepository repo;

  setUp(() => repo = InMemoryParcelsRepository(latency: Duration.zero));

  test('ParcelsBloc завантажує, фільтрує та сортує посилки', () async {
    final bloc = ParcelsBloc(repo)..add(const ParcelsSubscriptionRequested());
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
    final list = ParcelsBloc(repo)..add(const ParcelsSubscriptionRequested());
    await until(list, (s) => s.status == ParcelsStatus.success);

    final create = CreateParcelBloc(repo)
      ..add(const CreateParcelSubmitted(
        ParcelDraft(name: 'Laptop', trackingNumber: '20451111222233', carrier: Carrier.novaPoshta),
      ));
    final created = await until(create, (s) => s is ParcelCreateSuccess) as ParcelCreateSuccess;
    await until(list, (s) => s.byId(created.parcel.id) != null);

    final update = UpdateParcelBloc(repo)
      ..add(UpdateParcelSubmitted(
        original: created.parcel,
        draft: const ParcelDraft(
          name: 'Laptop Pro',
          trackingNumber: '20451111222233',
          carrier: Carrier.novaPoshta,
          status: ParcelStatus.delivered,
        ),
      ));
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
