import '../core/api_client.dart';
import '../models/room.dart';

class RoomFilter {
  final double? lat;
  final double? lng;
  final double? radiusKm;
  final num? minPrice;
  final num? maxPrice;
  final bool? wifi;
  final bool? kitchen;
  final bool? balcony;

  const RoomFilter({
    this.lat,
    this.lng,
    this.radiusKm,
    this.minPrice,
    this.maxPrice,
    this.wifi,
    this.kitchen,
    this.balcony,
  });

  Map<String, dynamic> toQuery() => {
    if (lat != null) 'lat': lat,
    if (lng != null) 'lng': lng,
    if (radiusKm != null) 'radiusKm': radiusKm,
    if (minPrice != null) 'minPrice': minPrice,
    if (maxPrice != null) 'maxPrice': maxPrice,
    if (wifi != null) 'wifi': wifi,
    if (kitchen != null) 'kitchen': kitchen,
    if (balcony != null) 'balcony': balcony,
  };
}

/// H1/H10/H12 - tim/loc phong tren ban do. H28-H30 - quan ly phong cua chu nha.
class RoomRepository {
  static Future<List<Room>> search(RoomFilter filter) => unwrapApi(
    () => ApiClient.instance.dio.get(
      '/api/rooms',
      queryParameters: filter.toQuery(),
    ),
    (data) => (data as List<dynamic>)
        .map((e) => Room.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  static Future<Room> detail(int id) => unwrapApi(
    () => ApiClient.instance.dio.get('/api/rooms/$id'),
    (data) => Room.fromJson(data as Map<String, dynamic>),
  );

  static Future<List<Room>> mine() => unwrapApi(
    () => ApiClient.instance.dio.get('/api/rooms/mine'),
    (data) => (data as List<dynamic>)
        .map((e) => Room.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  static Future<Room> create(Map<String, dynamic> body) => unwrapApi(
    () => ApiClient.instance.dio.post('/api/rooms', data: body),
    (data) => Room.fromJson(data as Map<String, dynamic>),
  );

  static Future<Room> update(int id, Map<String, dynamic> body) => unwrapApi(
    () => ApiClient.instance.dio.put('/api/rooms/$id', data: body),
    (data) => Room.fromJson(data as Map<String, dynamic>),
  );

  static Future<void> delete(int id) =>
      unwrapApi(() => ApiClient.instance.dio.delete('/api/rooms/$id'), (_) {});

  /// yeu cau 2 - trang "Phòng đang chờ duyệt".
  static Future<List<Room>> pending() => unwrapApi(
    () => ApiClient.instance.dio.get('/api/rooms/pending'),
    (data) => (data as List<dynamic>)
        .map((e) => Room.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  /// yeu cau 2 - chu nha bam "Xem thông báo", tat badge do.
  static Future<void> markReviewRead(int id) => unwrapApi(
    () => ApiClient.instance.dio.post('/api/rooms/$id/mark-review-read'),
    (_) {},
  );

  /// yeu cau 2/3 - chu nha sua lai phong dang cho duyet va gui lai.
  static Future<Room> resubmit(int id, Map<String, dynamic> body) => unwrapApi(
    () => ApiClient.instance.dio.put('/api/rooms/$id/resubmit', data: body),
    (data) => Room.fromJson(data as Map<String, dynamic>),
  );

  /// 2026-07-16 - chu nha "khieu nai" phan hoi lai 1 thong bao cua admin.
  static Future<void> submitAppeal(
    int roomId, {
    required String content,
    String? imageUrl,
  }) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/rooms/$roomId/appeals',
      data: {'content': content, 'imageUrl': imageUrl},
    ),
    (_) {},
  );
}
