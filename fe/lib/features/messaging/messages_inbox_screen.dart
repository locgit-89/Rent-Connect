import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../models/message.dart';
import '../../state/message_repository.dart';
import '../../state/unread_messages_provider.dart';
import 'chat_screen.dart';
import 'system_messages_screen.dart';

/// H17 (khach thue) / H31 (chu nha) - danh sach hoi thoai, chua xem thi mau xanh.
class MessagesInboxScreen extends ConsumerStatefulWidget {
  const MessagesInboxScreen({super.key});

  @override
  ConsumerState<MessagesInboxScreen> createState() =>
      _MessagesInboxScreenState();
}

class _MessagesInboxScreenState extends ConsumerState<MessagesInboxScreen> {
  List<InboxItem> _items = [];
  bool _loading = true;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    // Backend tra ve moi nhat truoc; dao nguoc de hoi thoai moi nhat nam
    // cuoi danh sach, giong Zalo/Messenger (Loi 6).
    final items = (await MessageRepository.inbox()).reversed.toList();
    if (mounted) {
      setState(() {
        _items = items;
        _loading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollController.hasClients) return;
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      });
    }
    final unreadCount = await MessageRepository.unreadCount();
    if (mounted) ref.read(unreadMessagesProvider.notifier).state = unreadCount;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
          ? const Center(child: Text('No messages yet.'))
          : ListView.separated(
              controller: _scrollController,
              itemCount: _items.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = _items[index];
                return Container(
                  color: item.unread ? AppColors.primarySurface : AppColors.surface,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundImage: item.otherUserAvatarUrl != null
                          ? NetworkImage(
                              AppConstants.fullUrl(item.otherUserAvatarUrl!),
                            )
                          : null,
                      child: item.otherUserAvatarUrl == null
                          ? const Icon(Icons.person)
                          : null,
                    ),
                    title: Text(
                      item.otherUserName,
                      style: TextStyle(
                        fontWeight: item.unread
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    subtitle: Text(
                      item.lastMessageContent,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Text(
                      DateFormat('HH:mm').format(item.lastMessageAt),
                    ),
                    onTap: () async {
                      if (item.otherUserId == 0) {
                        // Tin he thong khong gan duoc nguoi gui tu nhien (vd canh bao Admin).
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SystemMessagesScreen(),
                          ),
                        );
                        _load();
                        return;
                      }
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(
                            otherUserId: item.otherUserId,
                            otherUserName: item.otherUserName,
                            roomId: item.roomId,
                          ),
                        ),
                      );
                      _load();
                    },
                  ),
                );
              },
            ),
    );
  }
}
