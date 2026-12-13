import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/parcel.dart';

/// Контракт доступу до посилок користувача. Менеджер стану (ParcelsModel)
/// працює лише з цим інтерфейсом, тож реалізацію можна підмінити.
abstract interface class ParcelsRepository {
  /// Живий список посилок: оновлюється одразу після змін у базі.
  Stream<List<Parcel>> watchParcels(String uid);

  Future<List<Parcel>> getParcels(String uid);

  /// Новий ідентифікатор документа — потрібен, щоб завантажити фото
  /// у Storage ще до створення запису.
  String newId(String uid);

  Future<void> addParcel(String uid, Parcel parcel);
  Future<void> updateParcel(String uid, Parcel parcel);
  Future<void> deleteParcel(String uid, String id);
}

/// Cloud Firestore: users/{uid}/parcels/{parcelId}.
class FirestoreParcelsRepository implements ParcelsRepository {
  FirestoreParcelsRepository({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _parcels(String uid) =>
      _db.collection('users').doc(uid).collection('parcels');

  List<Parcel> _toList(QuerySnapshot<Map<String, dynamic>> snapshot) =>
      [for (final doc in snapshot.docs) Parcel.fromMap(doc.id, doc.data())];

  @override
  Stream<List<Parcel>> watchParcels(String uid) =>
      _parcels(uid).orderBy('updatedAt', descending: true).snapshots().map(_toList);

  @override
  Future<List<Parcel>> getParcels(String uid) async =>
      _toList(await _parcels(uid).orderBy('updatedAt', descending: true).get());

  @override
  String newId(String uid) => _parcels(uid).doc().id;

  @override
  Future<void> addParcel(String uid, Parcel parcel) => _parcels(uid).doc(parcel.id).set(parcel.toMap());

  @override
  Future<void> updateParcel(String uid, Parcel parcel) => _parcels(uid).doc(parcel.id).update(parcel.toMap());

  @override
  Future<void> deleteParcel(String uid, String id) => _parcels(uid).doc(id).delete();
}

/// Сховище в пам'яті з демо-даними — для тестів і роботи без мережі.
class InMemoryParcelsRepository implements ParcelsRepository {
  InMemoryParcelsRepository({List<Parcel>? initial}) : _items = initial ?? demoParcels();

  final List<Parcel> _items;
  final _changes = StreamController<List<Parcel>>.broadcast();
  int _nextId = 100;

  List<Parcel> get _sorted => List.of(_items)..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  void _emit() => _changes.add(_sorted);

  @override
  Stream<List<Parcel>> watchParcels(String uid) async* {
    yield _sorted;
    yield* _changes.stream;
  }

  @override
  Future<List<Parcel>> getParcels(String uid) async => _sorted;

  @override
  String newId(String uid) => '${_nextId++}';

  @override
  Future<void> addParcel(String uid, Parcel parcel) async {
    _items.add(parcel);
    _emit();
  }

  @override
  Future<void> updateParcel(String uid, Parcel parcel) async {
    final i = _items.indexWhere((p) => p.id == parcel.id);
    if (i >= 0) _items[i] = parcel;
    _emit();
  }

  @override
  Future<void> deleteParcel(String uid, String id) async {
    _items.removeWhere((p) => p.id == id);
    _emit();
  }

  static List<Parcel> demoParcels() => [
        Parcel(
          id: '1',
          name: 'Books',
          trackingNumber: '20450012345678',
          carrier: Carrier.novaPoshta,
          status: ParcelStatus.inTransit,
          updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
          from: 'Kyiv',
          to: 'Lviv',
          estimatedDelivery: DateTime.now().add(const Duration(days: 2)),
          photoUrl: 'assets/images/box.png',
        ),
        Parcel(
          id: '2',
          name: '',
          trackingNumber: '0412099887766',
          carrier: Carrier.ukrposhta,
          status: ParcelStatus.readyForPickup,
          updatedAt: DateTime.now().subtract(const Duration(hours: 3)),
          from: 'Odesa',
          to: 'Kyiv',
          estimatedDelivery: DateTime.now(),
        ),
        Parcel(
          id: '3',
          name: 'Sneakers',
          trackingNumber: '59000876543210',
          carrier: Carrier.novaPoshta,
          status: ParcelStatus.delivered,
          updatedAt: DateTime.now().subtract(const Duration(days: 12)),
          from: 'Dnipro',
          to: 'Kyiv',
          archived: true,
        ),
      ];
}
