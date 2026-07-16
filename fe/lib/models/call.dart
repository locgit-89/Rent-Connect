class Call {
  final int id;
  final int callerId;
  final String callerName;
  final int receiverId;
  final String receiverName;
  final String status; // MISSED | ANSWERED
  final DateTime startedAt;
  final DateTime? endedAt;
  final int durationSeconds;

  Call({
    required this.id,
    required this.callerId,
    required this.callerName,
    required this.receiverId,
    required this.receiverName,
    required this.status,
    required this.startedAt,
    this.endedAt,
    required this.durationSeconds,
  });

  factory Call.fromJson(Map<String, dynamic> json) => Call(
    id: json['id'] as int,
    callerId: json['callerId'] as int,
    callerName: json['callerName'] as String,
    receiverId: json['receiverId'] as int,
    receiverName: json['receiverName'] as String,
    status: json['status'] as String,
    // Loi 1 - server tra ve gio UTC (Instant, hau to "Z"); phai doi ve gio
    // dia phuong ngay tai day, giong cach message.dart da sua truoc do.
    startedAt: DateTime.parse(json['startedAt'] as String).toLocal(),
    endedAt: json['endedAt'] != null
        ? DateTime.parse(json['endedAt'] as String).toLocal()
        : null,
    durationSeconds: json['durationSeconds'] as int,
  );
}
