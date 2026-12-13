import 'dart:async';

import '../models/parcel.dart';

/// Контракт доступу до посилок. BLoC-и працюють лише з цим інтерфейсом:
/// у застосунку — FirestoreParcelsRepository, у тестах — InMemoryParcelsRepository.
abstract interface class ParcelsRepository {
  /// Поточний список посилок і всі його подальші зміни.
  Stream<List<Parcel>> watchParcels();

  Future<List<Parcel>> getParcels();

  /// Новий унікальний id — потрібен до збереження, щоб завантажити фото
  /// у Storage за шляхом users/{uid}/parcels/{id}/…
  String newId();

  Future<Parcel> addParcel(ParcelDraft draft, {String? id});

  Future<Parcel> updateParcel(Parcel parcel);

  Future<void> deleteParcel(String id);
}

/// Реалізація з даними в пам'яті (з лабораторної №5) — для тестів і демо.
/// Затримка імітує мережевий запит.
class InMemoryParcelsRepository implements ParcelsRepository {
  InMemoryParcelsRepository({this.latency = const Duration(milliseconds: 600)}) : _items = _seed();

  final Duration latency;
  final List<Parcel> _items;
  final _changes = StreamController<List<Parcel>>.broadcast();

  List<Parcel> get _snapshot => List.unmodifiable(_items);

  void _notify() => _changes.add(_snapshot);

  @override
  Stream<List<Parcel>> watchParcels() async* {
    yield await getParcels();
    yield* _changes.stream;
  }

  @override
  Future<List<Parcel>> getParcels() async {
    await Future.delayed(latency);
    return _snapshot;
  }

  @override
  String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  @override
  Future<Parcel> addParcel(ParcelDraft draft, {String? id}) async {
    await Future.delayed(latency);
    final parcel = Parcel(
      id: id ?? newId(),
      name: draft.name,
      trackingNumber: draft.trackingNumber,
      carrier: draft.carrier,
      status: draft.status,
      updatedAt: DateTime.now(),
      notes: draft.notes,
      from: draft.from,
      to: draft.to,
      estimatedDelivery: draft.estimatedDelivery ?? DateTime.now().add(const Duration(days: 3)),
      photoPath: draft.photoPath,
    );
    _items.insert(0, parcel);
    _notify();
    return parcel;
  }

  @override
  Future<Parcel> updateParcel(Parcel parcel) async {
    await Future.delayed(latency ~/ 2);
    final i = _items.indexWhere((p) => p.id == parcel.id);
    if (i < 0) throw StateError('Parcel ${parcel.id} not found');
    _items[i] = parcel;
    _notify();
    return parcel;
  }

  @override
  Future<void> deleteParcel(String id) async {
    await Future.delayed(latency);
    _items.removeWhere((p) => p.id == id);
    _notify();
  }

  static List<Parcel> _seed() {
    final now = DateTime.now();
    return [
      Parcel(
        id: '1',
        name: 'Books',
        trackingNumber: '20450012345678',
        carrier: Carrier.novaPoshta,
        status: ParcelStatus.inTransit,
        updatedAt: now.subtract(const Duration(hours: 2)),
        from: 'Kyiv',
        to: 'Lviv',
        estimatedDelivery: now.add(const Duration(days: 2)),
        photoPath: 'assets/images/box.png',
        notes: 'Подарунок для сестри',
      ),
      Parcel(
        id: '2',
        name: '',
        trackingNumber: '0412099887766',
        carrier: Carrier.ukrposhta,
        status: ParcelStatus.readyForPickup,
        updatedAt: now.subtract(const Duration(hours: 5)),
        from: 'Odesa',
        to: 'Kyiv',
        estimatedDelivery: now,
      ),
      Parcel(
        id: '3',
        name: '',
        trackingNumber: 'JD0141592653',
        carrier: Carrier.dhl,
        status: ParcelStatus.delivered,
        updatedAt: now.subtract(const Duration(days: 1)),
        from: 'Berlin',
        to: 'Kyiv',
        estimatedDelivery: now.subtract(const Duration(days: 1)),
      ),
      Parcel(
        id: '4',
        name: 'Headphones',
        trackingNumber: '20450098765432',
        carrier: Carrier.novaPoshta,
        status: ParcelStatus.accepted,
        updatedAt: now.subtract(const Duration(minutes: 30)),
        from: 'Kharkiv',
        to: 'Lviv',
        estimatedDelivery: now.add(const Duration(days: 3)),
      ),
      Parcel(
        id: '5',
        name: 'Sneakers',
        trackingNumber: '59000876543210',
        carrier: Carrier.novaPoshta,
        status: ParcelStatus.delivered,
        updatedAt: now.subtract(const Duration(days: 12)),
        from: 'Dnipro',
        to: 'Kyiv',
        estimatedDelivery: now.subtract(const Duration(days: 12)),
        archived: true,
      ),
    ];
  }
}
