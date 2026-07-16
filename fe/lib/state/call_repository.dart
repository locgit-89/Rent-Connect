import '../core/api_client.dart';
import '../models/call.dart';

/// H18/H21/H25/H32/H35/H44/H45 - lich su + dieu khien cuoc goi (signaling qua STOMP, xem AppWsClient).
class CallRepository {
  static Future<List<Call>> history() => unwrapApi(
    () => ApiClient.instance.dio.get('/api/calls/history'),
    (data) => (data as List<dynamic>)
        .map((e) => Call.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  static Future<Call> initiate(int receiverId) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/calls',
      data: {'receiverId': receiverId},
    ),
    (data) => Call.fromJson(data as Map<String, dynamic>),
  );

  static Future<Call> answer(int callId) => unwrapApi(
    () => ApiClient.instance.dio.post('/api/calls/$callId/answer'),
    (data) => Call.fromJson(data as Map<String, dynamic>),
  );

  static Future<Call> end(int callId, int durationSeconds) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/calls/$callId/end',
      data: {'durationSeconds': durationSeconds},
    ),
    (data) => Call.fromJson(data as Map<String, dynamic>),
  );

  /// Loi 9 - so cuoc goi nho chua xem, dung cho badge tren icon Cuoc goi.
  static Future<int> missedCount() => unwrapApi(
    () => ApiClient.instance.dio.get('/api/calls/missed-count'),
    (data) => data as int,
  );

  /// Goi khi mo trang lich su cuoc goi - xoa badge.
  static Future<void> markSeen() => unwrapApi(
    () => ApiClient.instance.dio.post('/api/calls/mark-seen'),
    (_) {},
  );
}
