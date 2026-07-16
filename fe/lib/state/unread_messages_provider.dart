import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Badge so tren icon "Tin nhan" (H1/H11A/H11B). Cap nhat tu:
/// - main.dart RootScreen: subscribe STOMP /user/queue/messages toan cuc (Loi 2).
/// - MessagesInboxScreen: sau khi user xem het hoi thoai.
final unreadMessagesProvider = StateProvider<int>((ref) => 0);

/// Badge so cuoc goi nho chua xem tren icon "Cuoc goi". Cap nhat tu:
/// - main.dart RootScreen: subscribe STOMP /user/queue/call-incoming va
///   /user/queue/call-ended toan cuc.
/// - CallsHistoryScreen: sau khi user xem lich su (mark-seen).
final missedCallsProvider = StateProvider<int>((ref) => 0);
