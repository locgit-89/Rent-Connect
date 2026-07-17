/// H28B - 1 dia chi cua chu nha, co the co nhieu Room cung dia chi (yeu cau 1+2).
class Address {
  final int id;
  final int ownerId;
  final String label;
  final String address;
  final double latitude;
  final double longitude;
  final int roomCount;

  Address({
    required this.id,
    required this.ownerId,
    required this.label,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.roomCount,
  });

  factory Address.fromJson(Map<String, dynamic> json) => Address(
    id: json['id'] as int,
    ownerId: json['ownerId'] as int,
    label: json['label'] as String,
    address: json['address'] as String,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    roomCount: json['roomCount'] as int,
  );

  @override
  String toString() => '$label ($address)';
}
