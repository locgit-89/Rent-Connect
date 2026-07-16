class RoomComment {
  final int id;
  final int roomId;
  final int userId;
  final String userName;
  final String? userAvatarUrl;
  final int? parentCommentId;
  final String content;
  final bool mine;
  final String? authorRole; // OWNER | TENANT | null
  final DateTime createdAt;
  final List<RoomComment> replies;

  RoomComment({
    required this.id,
    required this.roomId,
    required this.userId,
    required this.userName,
    this.userAvatarUrl,
    this.parentCommentId,
    required this.content,
    required this.mine,
    this.authorRole,
    required this.createdAt,
    required this.replies,
  });

  factory RoomComment.fromJson(Map<String, dynamic> json) => RoomComment(
    id: json['id'] as int,
    roomId: json['roomId'] as int,
    userId: json['userId'] as int,
    userName: json['userName'] as String,
    userAvatarUrl: json['userAvatarUrl'] as String?,
    parentCommentId: json['parentCommentId'] as int?,
    content: json['content'] as String,
    mine: json['mine'] as bool,
    authorRole: json['authorRole'] as String?,
    // Loi 1 - server tra ve gio UTC (Instant, hau to "Z"); phai doi ve gio
    // dia phuong ngay tai day, giong cach message.dart da sua truoc do.
    createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    replies: (json['replies'] as List<dynamic>? ?? [])
        .map((e) => RoomComment.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}
