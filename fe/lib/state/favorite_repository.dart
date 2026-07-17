import '../core/api_client.dart';
import '../models/room.dart';

/// H15/H23 - danh sach yeu thich.
class FavoriteRepository {
  static Future<List<Room>> list() => unwrapApi(
    () => ApiClient.instance.dio.get('/api/favorites'),
    (data) => (data as List<dynamic>)
        .map((e) => Room.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  static Future<void> add(int roomId) => unwrapApi(
    () => ApiClient.instance.dio.post('/api/favorites/$roomId'),
    (_) {},
  );

  static Future<void> remove(int roomId) => unwrapApi(
    () => ApiClient.instance.dio.delete('/api/favorites/$roomId'),
    (_) {},
  );
}
