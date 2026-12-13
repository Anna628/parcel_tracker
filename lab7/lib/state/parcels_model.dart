import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/parcel.dart';
import '../repositories/file_storage_repository.dart';
import '../repositories/parcels_repository.dart';
import '../repositories/tracking_repository.dart';
import '../services/monitoring.dart';
import 'auth_model.dart';

/// Список посилок поточного користувача (Provider).
/// Слухає Firestore через репозиторій і виконує створення, редагування,
/// архівування та видалення.
class ParcelsModel extends ChangeNotifier {
  ParcelsModel({
    required this._auth,
    required this._repository,
    required this._storage,
    required this._tracking,
  }) {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final AuthModel _auth;
  final ParcelsRepository _repository;
  final FileStorageRepository _storage;
  final TrackingRepository _tracking;

  String? _uid;
  StreamSubscription<List<Parcel>>? _sub;

  List<Parcel> parcels = [];
  bool loading = false;
  String? error;

  void _onAuthChanged() {
    final uid = _auth.user?.uid;
    if (uid == _uid) return;
    _uid = uid;
    _sub?.cancel();
    _sub = null;
    parcels = [];
    error = null;
    if (uid != null) _subscribe(uid);
    notifyListeners();
  }

  void _subscribe(String uid) {
    loading = true;
    _sub = _repository.watchParcels(uid).listen(
      (list) {
        parcels = list;
        loading = false;
        error = null;
        notifyListeners();
      },
      onError: (Object e) {
        loading = false;
        error = '$e';
        notifyListeners();
      },
    );
  }

  String get _requireUid => _uid ?? (throw StateError('Not signed in'));

  /// Потягнути вниз, щоб оновити: перечитує колекцію з сервера.
  Future<void> refresh() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      parcels = await _repository.getParcels(uid);
      error = null;
    } catch (e) {
      error = '$e';
    }
    notifyListeners();
  }

  Parcel? byId(String id) {
    for (final p in parcels) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Нова посилка. Фото (якщо є) спершу вантажиться у Storage.
  Future<Parcel> create({
    required String name,
    required String trackingNumber,
    required Carrier carrier,
    String? notes,
    File? photo,
  }) async {
    final uid = _requireUid;
    final id = _repository.newId(uid);
    final photoUrl = photo == null ? null : await _storage.uploadImage(StoragePaths.parcelPhoto(uid, id), photo);
    var parcel = Parcel(
      id: id,
      name: name,
      trackingNumber: trackingNumber,
      carrier: carrier,
      status: ParcelStatus.accepted,
      updatedAt: DateTime.now(),
      notes: notes,
      photoUrl: photoUrl,
    );
    parcel = await _applyTracking(parcel);
    await _repository.addParcel(uid, parcel);
    Analytics.parcelAdded(carrier.name);
    return parcel;
  }

  /// Редагування існуючої посилки.
  Future<Parcel> update(Parcel edited, {File? photo}) async {
    final uid = _requireUid;
    var parcel = edited.copyWith(updatedAt: DateTime.now());
    if (photo != null) {
      parcel = parcel.copyWith(photoUrl: await _storage.uploadImage(StoragePaths.parcelPhoto(uid, parcel.id), photo));
    }
    final old = byId(parcel.id);
    if (old != null && (old.trackingNumber != parcel.trackingNumber || old.carrier != parcel.carrier)) {
      parcel = await _applyTracking(parcel);
    }
    await _repository.updateParcel(uid, parcel);
    return parcel;
  }

  Future<void> setArchived(Parcel parcel, bool archived) =>
      _repository.updateParcel(_requireUid, parcel.copyWith(archived: archived));

  Future<void> delete(Parcel parcel) async {
    final uid = _requireUid;
    await _repository.deleteParcel(uid, parcel.id);
    if (parcel.photoUrl?.startsWith('http') ?? false) {
      await _storage.deleteFile(StoragePaths.parcelPhoto(uid, parcel.id));
    }
  }

  /// Запит до API перевізника (dio) і збереження нового статусу.
  /// Кидає [TrackingException], якщо статус отримати не вдалося.
  Future<Parcel> refreshStatus(Parcel parcel) async {
    final info = await _tracking.track(parcel.carrier, parcel.trackingNumber);
    final updated = _merge(parcel, info);
    await _repository.updateParcel(_requireUid, updated);
    return updated;
  }

  /// Під час створення статус не обов'язковий: якщо API недоступне — лишаємо «Прийнято».
  Future<Parcel> _applyTracking(Parcel parcel) async {
    try {
      return _merge(parcel, await _tracking.track(parcel.carrier, parcel.trackingNumber));
    } on TrackingException {
      return parcel;
    }
  }

  static Parcel _merge(Parcel parcel, TrackingInfo info) => parcel.copyWith(
        status: info.status,
        from: info.from,
        to: info.to,
        estimatedDelivery: info.estimatedDelivery,
        updatedAt: DateTime.now(),
      );

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _sub?.cancel();
    super.dispose();
  }
}
