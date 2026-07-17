import '../core/api_client.dart';
import '../models/map_marker.dart';
import '../models/room.dart';
import 'room_repository.dart';

/// H1/H10 (marker tren ban do, nhom theo dia chi) + H1G (danh sach phong
/// trong 1 dia chi) - yeu cau 1+2.
class MapRepository {
  static Future<List<MapMarker>> markers(RoomFilter filter) => unwrapApi(
    () => ApiClient.instance.dio.get(
      '/api/map/markers',
      queryParameters: filter.toQuery(),
    ),
    (data) => (data as List<dynamic>)
        .map((e) => MapMarker.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  /// H1G - danh sach phong AVAILABLE tai 1 dia chi khi bam icon tren ban do.
  static Future<List<Room>> roomsAtAddress(int addressId) => unwrapApi(
    () => ApiClient.instance.dio.get('/api/map/addresses/$addressId/rooms'),
    (data) => (data as List<dynamic>)
        .map((e) => Room.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}
