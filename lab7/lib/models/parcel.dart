import 'package:cloud_firestore/cloud_firestore.dart';

enum ParcelStatus { accepted, inTransit, readyForPickup, delivered }

enum Carrier {
  novaPoshta('Nova Poshta', 'assets/images/nova_poshta.png'),
  ukrposhta('Ukrposhta', 'assets/images/ukrposhta.png'),
  dhl('DHL Express', 'assets/images/dhl.png');

  const Carrier(this.title, this.logoAsset);

  final String title;
  final String? logoAsset;
}

/// Посилка. У Firestore лежить у підколекції users/{uid}/parcels/{id}.
class Parcel {
  const Parcel({
    required this.id,
    required this.name,
    required this.trackingNumber,
    required this.carrier,
    required this.status,
    required this.updatedAt,
    this.notes,
    this.from,
    this.to,
    this.estimatedDelivery,
    this.photoUrl,
    this.archived = false,
  });

  final String id;
  final String name;
  final String trackingNumber;
  final Carrier carrier;
  final ParcelStatus status;
  final DateTime updatedAt;
  final String? notes;
  final String? from;
  final String? to;
  final DateTime? estimatedDelivery;

  /// Посилання на фото посилки у Firebase Storage (або асет у демо-даних).
  final String? photoUrl;
  final bool archived;

  /// Заголовок картки: «Nova Poshta - Books» або просто назва перевізника.
  String get title =>
      name.trim().isEmpty ? carrier.title : '${carrier.title} - ${name.trim()}';

  Parcel copyWith({
    String? id,
    String? name,
    String? trackingNumber,
    Carrier? carrier,
    ParcelStatus? status,
    DateTime? updatedAt,
    String? notes,
    String? from,
    String? to,
    DateTime? estimatedDelivery,
    String? photoUrl,
    bool? archived,
    bool clearNotes = false,
  }) =>
      Parcel(
        id: id ?? this.id,
        name: name ?? this.name,
        trackingNumber: trackingNumber ?? this.trackingNumber,
        carrier: carrier ?? this.carrier,
        status: status ?? this.status,
        updatedAt: updatedAt ?? this.updatedAt,
        notes: clearNotes ? null : (notes ?? this.notes),
        from: from ?? this.from,
        to: to ?? this.to,
        estimatedDelivery: estimatedDelivery ?? this.estimatedDelivery,
        photoUrl: photoUrl ?? this.photoUrl,
        archived: archived ?? this.archived,
      );

  /// Документ Firestore → модель.
  factory Parcel.fromMap(String id, Map<String, dynamic> map) => Parcel(
        id: id,
        name: map['name'] as String? ?? '',
        trackingNumber: map['trackingNumber'] as String? ?? '',
        carrier: Carrier.values.asNameMap()[map['carrier']] ?? Carrier.novaPoshta,
        status: ParcelStatus.values.asNameMap()[map['status']] ?? ParcelStatus.accepted,
        updatedAt: _date(map['updatedAt']) ?? DateTime.now(),
        notes: map['notes'] as String?,
        from: map['from'] as String?,
        to: map['to'] as String?,
        estimatedDelivery: _date(map['estimatedDelivery']),
        photoUrl: map['photoUrl'] as String?,
        archived: map['archived'] as bool? ?? false,
      );

  /// Модель → поля документа Firestore (id — це ідентифікатор документа).
  Map<String, dynamic> toMap() => {
        'name': name,
        'trackingNumber': trackingNumber,
        'carrier': carrier.name,
        'status': status.name,
        'updatedAt': Timestamp.fromDate(updatedAt),
        'notes': notes,
        'from': from,
        'to': to,
        'estimatedDelivery': estimatedDelivery == null ? null : Timestamp.fromDate(estimatedDelivery!),
        'photoUrl': photoUrl,
        'archived': archived,
      };

  static DateTime? _date(Object? value) => switch (value) {
        Timestamp t => t.toDate(),
        DateTime d => d,
        _ => null,
      };
}
