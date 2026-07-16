import '../core/api_client.dart';
import '../models/notification.dart';

/// H27A - thong bao hop dong xanh/vang/do.
class NotificationRepository {
  static Future<List<AppNotification>> list() => unwrapApi(
    () => ApiClient.instance.dio.get('/api/notifications'),
    (data) => (data as List<dynamic>)
        .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  static Future<void> markRead(int id) => unwrapApi(
    () => ApiClient.instance.dio.post('/api/notifications/$id/read'),
    (_) {},
  );
}
