import '../core/api_client.dart';
import '../models/comment.dart';

/// H3/H24/H24B/H24C/H24D - binh luan.
class CommentRepository {
  static Future<List<RoomComment>> list(int roomId) => unwrapApi(
    () => ApiClient.instance.dio.get('/api/rooms/$roomId/comments'),
    (data) => (data as List<dynamic>)
        .map((e) => RoomComment.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  static Future<RoomComment> create(
    int roomId,
    String content, {
    int? parentCommentId,
  }) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/rooms/$roomId/comments',
      data: {'content': content, 'parentCommentId': parentCommentId},
    ),
    (data) => RoomComment.fromJson(data as Map<String, dynamic>),
  );

  static Future<RoomComment> update(int commentId, String content) => unwrapApi(
    () => ApiClient.instance.dio.put(
      '/api/comments/$commentId',
      data: {'content': content},
    ),
    (data) => RoomComment.fromJson(data as Map<String, dynamic>),
  );

  static Future<void> delete(int commentId) => unwrapApi(
    () => ApiClient.instance.dio.delete('/api/comments/$commentId'),
    (_) {},
  );

  static Future<void> reportComment(int commentId, String reason) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/comments/$commentId/reports',
      data: {'reason': reason},
    ),
    (_) {},
  );

  static Future<void> reportRoom(int roomId, String reason) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/rooms/$roomId/reports',
      data: {'reason': reason},
    ),
    (_) {},
  );

  /// Loi 7 - chi chu nha hoac khach da/dang thue moi duoc viet nhan xet.
  static Future<bool> canComment(int roomId) => unwrapApi(
    () => ApiClient.instance.dio.get('/api/rooms/$roomId/can-comment'),
    (data) => data as bool,
  );
}
