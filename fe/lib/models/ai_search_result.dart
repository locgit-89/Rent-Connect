import 'room.dart';

/// Yeu cau 1 (H10) - ket qua tim kiem bang AI tra ve tu backend.
class AiSearchResult {
  final bool matched;
  final bool nearby;
  final String? message;
  final Room? room;

  AiSearchResult({
    required this.matched,
    required this.nearby,
    this.message,
    this.room,
  });

  factory AiSearchResult.fromJson(Map<String, dynamic> json) =>
      AiSearchResult(
        matched: json['matched'] as bool,
        nearby: json['nearby'] as bool,
        message: json['message'] as String?,
        room: json['room'] != null
            ? Room.fromJson(json['room'] as Map<String, dynamic>)
            : null,
      );
}
