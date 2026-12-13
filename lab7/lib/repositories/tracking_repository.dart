import 'package:dio/dio.dart';

import '../models/parcel.dart';

/// Відповідь сервісу відстеження перевізника.
class TrackingInfo {
  const TrackingInfo({required this.status, this.statusText, this.from, this.to, this.estimatedDelivery});

  final ParcelStatus status;
  final String? statusText;
  final String? from;
  final String? to;
  final DateTime? estimatedDelivery;
}

class TrackingException implements Exception {
  const TrackingException(this.reason);

  /// notFound — перевізник не знає такого номера; unsupported — для цього
  /// перевізника немає API; network — немає з'єднання чи сервер не відповів.
  final TrackingReason reason;
}

enum TrackingReason { notFound, unsupported, network }

/// Контракт отримання статусу посилки зі стороннього REST API.
abstract interface class TrackingRepository {
  Future<TrackingInfo> track(Carrier carrier, String trackingNumber);
}

/// Публічне API «Нової пошти» (https://api.novaposhta.ua/v2.0/json/).
/// Для відстеження за номером ТТН ключ API не обов'язковий.
class NovaPoshtaTrackingRepository implements TrackingRepository {
  NovaPoshtaTrackingRepository({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: 'https://api.novaposhta.ua/v2.0/json/',
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 8),
              headers: {'Content-Type': 'application/json'},
            ));

  final Dio _dio;

  @override
  Future<TrackingInfo> track(Carrier carrier, String trackingNumber) async {
    if (carrier != Carrier.novaPoshta) throw const TrackingException(TrackingReason.unsupported);

    final Response<dynamic> response;
    try {
      response = await _dio.post<dynamic>('', data: {
        'apiKey': '',
        'modelName': 'TrackingDocument',
        'calledMethod': 'getStatusDocuments',
        'methodProperties': {
          'Documents': [
            {'DocumentNumber': trackingNumber, 'Phone': ''},
          ],
        },
      });
    } on DioException {
      throw const TrackingException(TrackingReason.network);
    }

    final body = response.data;
    final data = body is Map ? body['data'] : null;
    if (data is! List || data.isEmpty) throw const TrackingException(TrackingReason.network);
    final doc = Map<String, dynamic>.from(data.first as Map);

    final code = int.tryParse('${doc['StatusCode']}') ?? 3;
    final status = statusFromCode(code);
    if (status == null) throw const TrackingException(TrackingReason.notFound);

    return TrackingInfo(
      status: status,
      statusText: _text(doc['Status']),
      from: _text(doc['CitySender']),
      to: _text(doc['CityRecipient']),
      estimatedDelivery: _parseDate(_text(doc['ScheduledDeliveryDate'])),
    );
  }

  /// Коди статусів «Нової пошти» → статуси застосунку. null — номер не знайдено.
  static ParcelStatus? statusFromCode(int code) => switch (code) {
        1 => ParcelStatus.accepted,
        2 || 3 => null,
        7 || 8 => ParcelStatus.readyForPickup,
        9 || 10 || 11 => ParcelStatus.delivered,
        _ => ParcelStatus.inTransit,
      };

  static String? _text(Object? v) {
    final s = v?.toString().trim();
    return s == null || s.isEmpty ? null : s;
  }

  /// «05.12.2026 14:00:00» або «2026-12-05 14:00:00».
  static DateTime? _parseDate(String? value) {
    if (value == null) return null;
    final dmy = RegExp(r'^(\d{2})\.(\d{2})\.(\d{4})').firstMatch(value);
    if (dmy != null) {
      return DateTime(int.parse(dmy[3]!), int.parse(dmy[2]!), int.parse(dmy[1]!));
    }
    return DateTime.tryParse(value);
  }
}
