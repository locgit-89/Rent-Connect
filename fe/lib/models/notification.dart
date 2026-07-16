/// type: CONTRACT_NEW=xanh, CONTRACT_AMEND=vang, CONTRACT_END=do (H27A).
class AppNotification {
  final int id;
  final int? roomId;
  final String? roomTitle;
  final String type;
  final String title;
  final String? content;
  final bool read;
  final bool pending;
  final int? relatedTempId;
  final int? contractId;
  final DateTime createdAt;

  AppNotification({
    required this.id,
    this.roomId,
    this.roomTitle,
    required this.type,
    required this.title,
    this.content,
    required this.read,
    required this.pending,
    this.relatedTempId,
    this.contractId,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as int,
        roomId: json['roomId'] as int?,
        roomTitle: json['roomTitle'] as String?,
        type: json['type'] as String,
        title: json['title'] as String,
        content: json['content'] as String?,
        read: json['read'] as bool,
        pending: json['pending'] as bool,
        relatedTempId: json['relatedTempId'] as int?,
        contractId: json['contractId'] as int?,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
