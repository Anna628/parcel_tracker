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
    this.photoPath,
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

  /// Фото посилки: посилка з Firebase Storage (https://…),
  /// локальний файл (ще не завантажений) або асет-заглушка.
  final String? photoPath;
  final bool archived;

  // ---------- Серіалізація для Cloud Firestore ----------

  /// Документ users/{uid}/parcels/{id}.
  factory Parcel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    DateTime? date(Object? v) => v is Timestamp ? v.toDate() : null;
    return Parcel(
      id: doc.id,
      name: d['name'] as String? ?? '',
      trackingNumber: d['trackingNumber'] as String? ?? '',
      carrier: Carrier.values.asNameMap()[d['carrier']] ?? Carrier.novaPoshta,
      status: ParcelStatus.values.asNameMap()[d['status']] ?? ParcelStatus.accepted,
      updatedAt: date(d['updatedAt']) ?? DateTime.now(),
      notes: d['notes'] as String?,
      from: d['from'] as String?,
      to: d['to'] as String?,
      estimatedDelivery: date(d['estimatedDelivery']),
      photoPath: d['photoUrl'] as String?,
      archived: d['archived'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'trackingNumber': trackingNumber,
    'carrier': carrier.name,
    'status': status.name,
    'notes': notes,
    'from': from,
    'to': to,
    'estimatedDelivery': estimatedDelivery == null ? null : Timestamp.fromDate(estimatedDelivery!),
    'photoUrl': photoPath,
    'archived': archived,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  /// Заголовок картки: «Nova Poshta - Books» або просто назва перевізника.
  String get title => name.trim().isEmpty ? carrier.title : '${carrier.title} - ${name.trim()}';

  Parcel copyWith({
    String? name,
    String? trackingNumber,
    Carrier? carrier,
    ParcelStatus? status,
    DateTime? updatedAt,
    String? Function()? notes,
    String? Function()? from,
    String? Function()? to,
    DateTime? Function()? estimatedDelivery,
    String? Function()? photoPath,
    bool? archived,
  }) => Parcel(
    id: id,
    name: name ?? this.name,
    trackingNumber: trackingNumber ?? this.trackingNumber,
    carrier: carrier ?? this.carrier,
    status: status ?? this.status,
    updatedAt: updatedAt ?? this.updatedAt,
    // Функції дозволяють явно передати null («очистити поле»).
    notes: notes != null ? notes() : this.notes,
    from: from != null ? from() : this.from,
    to: to != null ? to() : this.to,
    estimatedDelivery: estimatedDelivery != null ? estimatedDelivery() : this.estimatedDelivery,
    photoPath: photoPath != null ? photoPath() : this.photoPath,
    archived: archived ?? this.archived,
  );
}

/// Дані форми створення / редагування посилки (ще без id).
class ParcelDraft {
  const ParcelDraft({
    required this.name,
    required this.trackingNumber,
    required this.carrier,
    this.status = ParcelStatus.accepted,
    this.notes,
    this.from,
    this.to,
    this.estimatedDelivery,
    this.photoPath,
  });

  final String name;
  final String trackingNumber;
  final Carrier carrier;
  final ParcelStatus status;
  final String? notes;
  final String? from;
  final String? to;
  final DateTime? estimatedDelivery;
  final String? photoPath;

  ParcelDraft withPhoto(String? photo) => ParcelDraft(
    name: name,
    trackingNumber: trackingNumber,
    carrier: carrier,
    status: status,
    notes: notes,
    from: from,
    to: to,
    estimatedDelivery: estimatedDelivery,
    photoPath: photo,
  );

  /// Фото обрано з камери/галереї і ще не завантажено в хмару.
  bool get hasLocalPhoto => photoPath != null && !photoPath!.startsWith('http') && !photoPath!.startsWith('assets/');

  /// Застосовує зміни з форми до наявної посилки.
  Parcel applyTo(Parcel p) => p.copyWith(
    name: name,
    trackingNumber: trackingNumber,
    carrier: carrier,
    status: status,
    updatedAt: DateTime.now(),
    notes: () => notes,
    from: () => from,
    to: () => to,
    estimatedDelivery: () => estimatedDelivery,
    photoPath: () => photoPath,
  );
}
