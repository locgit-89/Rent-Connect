/// H1/H10 - 1 icon tren ban do = 1 dia chi (yeu cau 1+2). Icon khong hien
/// gia trong bat ky truong hop nao (dieu chinh 2026-07-13) - gia phong chi
/// thay duoc sau khi bam icon mo H1G (danh sach phong cua dia chi do).
class MapMarker {
  final int addressId;
  final String label;
  final String address;
  final double latitude;
  final double longitude;
  final int roomCount;
  final double? distanceKm;

  /// Yeu cau 5+6 (2026-07-15) - "default" (cong khai), "pink" (phong trong
  /// cua chinh chu nha dang xem), "yellow" (dang cho thue, chi chu nha/khach
  /// dang o thay), "black" (cho khach xac nhan, chi chu nha/khach do thay).
  final String color;

  MapMarker({
    required this.addressId,
    required this.label,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.roomCount,
    this.distanceKm,
    this.color = 'default',
  });

  factory MapMarker.fromJson(Map<String, dynamic> json) => MapMarker(
    addressId: json['addressId'] as int,
    label: json['label'] as String,
    address: json['address'] as String,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    roomCount: json['roomCount'] as int,
    distanceKm: (json['distanceKm'] as num?)?.toDouble(),
    color: json['color'] as String? ?? 'default',
  );

  /// Dung khi AI search tim thay 1 phong cu the (co the o dia chi chua tung
  /// nam trong danh sach marker dang tai, vd o xa khu vuc dang xem) - dung
  /// tam de highlight ngay ma khong can goi lai API markers.
  factory MapMarker.fromRoom({
    required int addressId,
    required String? addressLabel,
    required String address,
    required double latitude,
    required double longitude,
    double? distanceKm,
  }) => MapMarker(
    addressId: addressId,
    label: addressLabel ?? address,
    address: address,
    latitude: latitude,
    longitude: longitude,
    roomCount: 1,
    distanceKm: distanceKm,
  );
}
