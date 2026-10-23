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

  Parcel copyWith({ParcelStatus? status, bool? archived, DateTime? updatedAt}) =>
      Parcel(
        id: id,
        name: name,
        trackingNumber: trackingNumber,
        carrier: carrier,
        status: status ?? this.status,
        updatedAt: updatedAt ?? this.updatedAt,
        notes: notes,
        from: from,
        to: to,
        estimatedDelivery: estimatedDelivery,
        photoPath: photoPath,
        archived: archived ?? this.archived,
      );
}
