class ChatMessage {
  final int id;
  final int? senderId;
  final String senderName;
  final int receiverId;
  final int? roomId;
  final String? notificationType; // CONTRACT_NEW | CONTRACT_AMEND | CONTRACT_END
  final String content;
  // yeu cau 1 (2026-07-16) - anh dinh kem (vd anh hoa don dien/nuoc H42).
  final String? imageUrl;
  final bool system;
  final bool read;
  final DateTime createdAt;

  ChatMessage({
    required this.id,
    this.senderId,
    required this.senderName,
    required this.receiverId,
    this.roomId,
    this.notificationType,
    required this.content,
    this.imageUrl,
    required this.system,
    required this.read,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: json['id'] as int,
    senderId: json['senderId'] as int?,
    senderName: json['senderName'] as String,
    receiverId: json['receiverId'] as int,
    roomId: json['roomId'] as int?,
    notificationType: json['notificationType'] as String?,
    content: json['content'] as String,
    imageUrl: json['imageUrl'] as String?,
    system: json['system'] as bool,
    read: json['read'] as bool,
    // Loi 2 - server tra ve gio UTC (Instant, hau to "Z"); neu khong doi ve
    // gio dia phuong ngay tai day, moi noi hien thi ve sau (ChatScreen,
    // MessagesInboxScreen, SystemMessagesScreen) se in nham gio UTC thay vi
    // gio thuc te tren thiet bi.
    createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
  );
}

class InboxItem {
  final int otherUserId;
  final String otherUserName;
  final String? otherUserAvatarUrl;
  final String lastMessageContent;
  final DateTime lastMessageAt;
  final bool unread;
  final int? roomId;

  InboxItem({
    required this.otherUserId,
    required this.otherUserName,
    this.otherUserAvatarUrl,
    required this.lastMessageContent,
    required this.lastMessageAt,
    required this.unread,
    this.roomId,
  });

  factory InboxItem.fromJson(Map<String, dynamic> json) => InboxItem(
    otherUserId: json['otherUserId'] as int,
    otherUserName: json['otherUserName'] as String,
    otherUserAvatarUrl: json['otherUserAvatarUrl'] as String?,
    lastMessageContent: json['lastMessageContent'] as String,
    // Loi 2 - xem ghi chu o ChatMessage.fromJson ben tren.
    lastMessageAt: DateTime.parse(json['lastMessageAt'] as String).toLocal(),
    unread: json['unread'] as bool,
    roomId: json['roomId'] as int?,
  );
}
