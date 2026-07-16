import '../core/api_client.dart';
import '../models/message.dart';

/// H17/H20/H26/H31/H34/H46 - tin nhan qua REST (lich su) + STOMP (realtime, xem AppWsClient).
class MessageRepository {
  static Future<List<InboxItem>> inbox() => unwrapApi(
    () => ApiClient.instance.dio.get('/api/messages/inbox'),
    (data) => (data as List<dynamic>)
        .map((e) => InboxItem.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  static Future<List<ChatMessage>> conversation(int otherUserId) => unwrapApi(
    () => ApiClient.instance.dio.get('/api/messages/conversation/$otherUserId'),
    (data) => (data as List<dynamic>)
        .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  static Future<ChatMessage> send(int receiverId, String content) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/messages',
      data: {'receiverId': receiverId, 'content': content},
    ),
    (data) => ChatMessage.fromJson(data as Map<String, dynamic>),
  );

  /// H46 - chu nha gui cho tat ca khach dang thue.
  static Future<void> broadcast(String content) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/messages/broadcast',
      data: {'content': content},
    ),
    (_) {},
  );

  /// Loi 9 - so luong dung cho badge tren icon Tin nhan.
  static Future<int> unreadCount() => unwrapApi(
    () => ApiClient.instance.dio.get('/api/messages/unread-count'),
    (data) => data as int,
  );

  /// Tin he thong khong co nguoi gui tu nhien (vd canh bao Admin).
  static Future<List<ChatMessage>> systemOnly() => unwrapApi(
    () => ApiClient.instance.dio.get('/api/messages/system'),
    (data) => (data as List<dynamic>)
        .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}
