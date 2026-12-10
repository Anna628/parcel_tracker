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

  /// Шлях до фото посилки. Поки камера не підключена — тут лежить
  /// шлях до асету-заглушки.
  final String? photoPath;
  final bool archived;

  /// Заголовок картки: «Nova Poshta - Books» або просто назва перевізника.
  String get title =>
      name.trim().isEmpty ? carrier.title : '${carrier.title} - ${name.trim()}';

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
  }) =>
      Parcel(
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
