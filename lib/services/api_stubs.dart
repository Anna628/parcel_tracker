import 'dart:math';

import '../models/parcel.dart';

/// ЗАГЛУШКИ БЕКЕНДУ.
///
/// Авторизація вже працює через Firebase Auth (див. auth_repository.dart).
/// Класи нижче поки імітують мережеві запити (затримка + дані в пам'яті).
/// Щоб підключити справжній сервер, достатньо замінити реалізацію методів
/// на HTTP-запити — інтерфейс для UI лишиться тим самим.

const _latency = Duration(milliseconds: 700);

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class PhoneApi {
  String? _pendingCode;

  /// Повертає код, щоб показати його в демо-режимі (замість SMS).
  // TODO(backend): POST /phone/send-code — код має приходити лише в SMS.
  Future<String> sendCode(String phone) async {
    await Future.delayed(_latency);
    _pendingCode = (1000 + Random().nextInt(9000)).toString();
    return _pendingCode!;
  }

  // TODO(backend): POST /phone/verify — сервер має перевіряти код із SMS.
  /// Демо-режим: підходить будь-який код із 4 цифр.
  Future<void> verify(String phone, String code) async {
    await Future.delayed(_latency);
    if (!RegExp(r'^\d{4}$').hasMatch(code)) throw ApiException('wrong_code');
    _pendingCode = null;
  }
}

class ParcelsApi {
  final List<Parcel> _db = [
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
      photoPath: 'assets/images/box.png',
    ),
    Parcel(
      id: '2',
      name: '',
      trackingNumber: '0412099887766',
      carrier: Carrier.ukrposhta,
      status: ParcelStatus.readyForPickup,
      updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
      from: 'Odesa',
      to: 'Kyiv',
      estimatedDelivery: DateTime.now(),
    ),
    Parcel(
      id: '3',
      name: '',
      trackingNumber: 'JD0141592653',
      carrier: Carrier.dhl,
      status: ParcelStatus.delivered,
      updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
      from: 'Berlin',
      to: 'Kyiv',
      estimatedDelivery: DateTime.now().subtract(const Duration(days: 1)),
    ),
    Parcel(
      id: '4',
      name: 'Sneakers',
      trackingNumber: '59000876543210',
      carrier: Carrier.novaPoshta,
      status: ParcelStatus.delivered,
      updatedAt: DateTime.now().subtract(const Duration(days: 12)),
      from: 'Dnipro',
      to: 'Kyiv',
      estimatedDelivery: DateTime.now().subtract(const Duration(days: 12)),
      archived: true,
    ),
  ];

  // TODO(backend): GET /parcels
  Future<List<Parcel>> fetchAll() async {
    await Future.delayed(_latency);
    return List.of(_db);
  }

  // TODO(backend): POST /parcels — сервер має сам визначати статус,
  // маршрут і дату доставки через API перевізника.
  Future<Parcel> create({
    required String name,
    required String trackingNumber,
    required Carrier carrier,
    String? notes,
    String? photoPath,
  }) async {
    await Future.delayed(_latency);
    final parcel = Parcel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      trackingNumber: trackingNumber,
      carrier: carrier,
      status: ParcelStatus.accepted,
      updatedAt: DateTime.now(),
      notes: notes,
      estimatedDelivery: DateTime.now().add(const Duration(days: 3)),
      photoPath: photoPath,
    );
    _db.insert(0, parcel);
    return parcel;
  }

  // TODO(backend): PATCH /parcels/{id}
  Future<Parcel> setArchived(String id, bool archived) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final i = _db.indexWhere((p) => p.id == id);
    _db[i] = _db[i].copyWith(archived: archived);
    return _db[i];
  }

  // TODO(backend): DELETE /parcels/{id}
  Future<void> delete(String id) async {
    await Future.delayed(_latency);
    _db.removeWhere((p) => p.id == id);
  }
}

/// TODO(native): підключити image_picker / mobile_scanner.
class DeviceStubs {
  /// Імітує фото з камери — повертає асет-заглушку.
  static Future<String> takePhoto() async {
    await Future.delayed(const Duration(milliseconds: 600));
    return 'assets/images/box.png';
  }

  /// Імітує сканування штрихкоду — повертає випадковий трек-номер.
  static Future<String> scanBarcode() async {
    await Future.delayed(const Duration(milliseconds: 1500));
    final r = Random();
    return '2045${List.generate(10, (_) => r.nextInt(10)).join()}';
  }
}
