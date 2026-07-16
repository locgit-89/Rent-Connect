class Room {
  final int id;
  final int ownerId;
  final String ownerName;
  final String title;
  final String? description;
  final double? area;
  final int addressId;
  final String? addressLabel;
  final String address;
  final double latitude;
  final double longitude;
  final num price;
  final String priceLabel;
  final bool hasWifi;
  final bool hasKitchen;
  final bool hasBalcony;
  final String status; // AVAILABLE | PENDING_CONFIRMATION | RENTED
  final List<String> images;
  final double avgRating;
  final int ratingCount;
  final bool favorite;
  final bool owner;
  final double? distanceKm;
  // yeu cau 2/3/6 (2026-07-15)
  final String? reviewMessage;
  final bool reviewMessageRead;
  final bool photosEdited;
  final bool descriptionEdited;
  final int? reportCount;

  Room({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.title,
    this.description,
    this.area,
    required this.addressId,
    this.addressLabel,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.price,
    required this.priceLabel,
    required this.hasWifi,
    required this.hasKitchen,
    required this.hasBalcony,
    required this.status,
    required this.images,
    required this.avgRating,
    required this.ratingCount,
    required this.favorite,
    required this.owner,
    this.distanceKm,
    this.reviewMessage,
    this.reviewMessageRead = true,
    this.photosEdited = false,
    this.descriptionEdited = false,
    this.reportCount,
  });

  factory Room.fromJson(Map<String, dynamic> json) => Room(
    id: json['id'] as int,
    ownerId: json['ownerId'] as int,
    ownerName: json['ownerName'] as String,
    title: json['title'] as String,
    description: json['description'] as String?,
    area: (json['area'] as num?)?.toDouble(),
    addressId: json['addressId'] as int,
    addressLabel: json['addressLabel'] as String?,
    address: json['address'] as String,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    price: json['price'] as num,
    priceLabel: json['priceLabel'] as String,
    hasWifi: json['hasWifi'] as bool,
    hasKitchen: json['hasKitchen'] as bool,
    hasBalcony: json['hasBalcony'] as bool,
    status: json['status'] as String,
    images: (json['images'] as List<dynamic>).map((e) => e as String).toList(),
    avgRating: (json['avgRating'] as num).toDouble(),
    ratingCount: json['ratingCount'] as int,
    favorite: json['favorite'] as bool,
    owner: json['owner'] as bool,
    distanceKm: (json['distanceKm'] as num?)?.toDouble(),
    reviewMessage: json['reviewMessage'] as String?,
    reviewMessageRead: json['reviewMessageRead'] as bool? ?? true,
    photosEdited: json['photosEdited'] as bool? ?? false,
    descriptionEdited: json['descriptionEdited'] as bool? ?? false,
    reportCount: (json['reportCount'] as num?)?.toInt(),
  );
}
