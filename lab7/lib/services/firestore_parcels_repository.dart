import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/parcel.dart';
import 'parcels_repository.dart';

/// Посилки користувача в Cloud Firestore.
///
/// Структура:
///   users/{uid}/parcels/{parcelId}                — документ посилки
///   users/{uid}/parcels/{parcelId}/history/{id}   — журнал змін статусу
class FirestoreParcelsRepository implements ParcelsRepository {
  FirestoreParcelsRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _db = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('User is not signed in');
    return uid;
  }

  CollectionReference<Map<String, dynamic>> get _parcels => _db.collection('users').doc(_uid).collection('parcels');

  /// Спочатку нові: сортування виконує Firestore (orderBy).
  Query<Map<String, dynamic>> get _query => _parcels.orderBy('updatedAt', descending: true);

  /// Синхронізація в реальному часі: snapshots() видає новий список
  /// після кожної зміни — з цього або іншого пристрою.
  @override
  Stream<List<Parcel>> watchParcels() => _query.snapshots().map((snap) => snap.docs.map(Parcel.fromFirestore).toList());

  @override
  Future<List<Parcel>> getParcels() async {
    final snap = await _query.get();
    return snap.docs.map(Parcel.fromFirestore).toList();
  }

  @override
  String newId() => _parcels.doc().id;

  @override
  Future<Parcel> addParcel(ParcelDraft draft, {String? id}) async {
    final ref = _parcels.doc(id);
    final parcel = Parcel(
      id: ref.id,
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
    // Документ посилки та перший запис історії — однією атомарною операцією.
    final batch = _db.batch()
      ..set(ref, {...parcel.toFirestore(), 'createdAt': FieldValue.serverTimestamp()})
      ..set(ref.collection('history').doc(), _historyEntry(parcel.status));
    await batch.commit();
    return parcel;
  }

  @override
  Future<Parcel> updateParcel(Parcel parcel) async {
    final ref = _parcels.doc(parcel.id);
    await _db.runTransaction((tx) async {
      final current = await tx.get(ref);
      final oldStatus = current.data()?['status'];
      tx.update(ref, parcel.toFirestore());
      if (oldStatus != parcel.status.name) {
        tx.set(ref.collection('history').doc(), _historyEntry(parcel.status));
      }
    });
    return parcel;
  }

  @override
  Future<void> deleteParcel(String id) async {
    final ref = _parcels.doc(id);
    // Firestore не видаляє підколекції разом із документом — прибираємо історію вручну.
    final history = await ref.collection('history').get();
    final batch = _db.batch();
    for (final doc in history.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(ref);
    await batch.commit();
  }

  static Map<String, dynamic> _historyEntry(ParcelStatus status) => {
    'status': status.name,
    'changedAt': FieldValue.serverTimestamp(),
  };
}
