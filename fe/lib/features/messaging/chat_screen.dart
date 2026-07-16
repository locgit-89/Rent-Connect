import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/ws_client.dart';
import '../../models/message.dart';
import '../../state/auth_provider.dart';
import '../../state/message_repository.dart';
import 'contract_status_screen.dart';

/// H20/H26/H31/H34 - man hinh nhan tin 1-1, realtime qua WebSocket.
class ChatScreen extends ConsumerStatefulWidget {
  final int otherUserId;
  final String otherUserName;
  final int? roomId;

  const ChatScreen({
    super.key,
    required this.otherUserId,
    required this.otherUserName,
    this.roomId,
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final List<ChatMessage> _messages = [];
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  void Function()? _unsubscribe;
  int? _roomId;

  @override
  void initState() {
    super.initState();
    _roomId = widget.roomId;
    _load();
    _unsubscribe = AppWsClient.instance.subscribe('/user/queue/messages', (
      body,
    ) {
      final message = ChatMessage.fromJson(body);
      if (message.senderId == widget.otherUserId) {
        setState(() {
          _messages.add(message);
          _roomId ??= message.roomId;
        });
        _scrollToBottom();
      }
    });
  }

  @override
  void dispose() {
    _unsubscribe?.call();
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Loi 6 - tin nhan moi nhat luon hien tren man hinh, khong phai keo tay.
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _load() async {
    final history = await MessageRepository.conversation(widget.otherUserId);
    if (mounted) {
      setState(() {
        _messages.clear();
        _messages.addAll(history);
        if (_roomId == null) {
          for (final m in history) {
            if (m.roomId != null) _roomId = m.roomId;
          }
        }
      });
      _scrollToBottom();
    }
  }

  /// Nen va mau chu luon duoc chi dinh cung nhau theo tung loai bubble, khong
  /// bao gio dua vao mau chu mac dinh cua theme - day la nguyen nhan goc cua
  /// loi "nen va chu gan giong nhau" da phat hien (bubble nhat mau + theme co
  /// the doi chu sang trang lam chim noi dung).
  Color _bubbleColor(ChatMessage m, bool mine) {
    if (!m.system) return mine ? AppColors.bubbleMineBg : AppColors.bubbleOtherBg;
    return switch (m.notificationType) {
      'CONTRACT_NEW' => AppColors.primarySurface,
      'CONTRACT_AMEND' => AppColors.amberSurface,
      'CONTRACT_END' => AppColors.dangerSurface,
      _ => AppColors.amberSurface,
    };
  }

  Color _bubbleTextColor(ChatMessage m, bool mine) {
    if (!m.system) return mine ? AppColors.bubbleMineText : AppColors.bubbleOtherText;
    return AppColors.textPrimary;
  }

  Color _bubbleTimeColor(ChatMessage m, bool mine) {
    if (!m.system && mine) return Colors.white70;
    return AppColors.textSecondary;
  }

  Future<void> _send() async {
    final content = _inputController.text.trim();
    if (content.isEmpty) return;
    _inputController.clear();

    final myId = ref
        .read(authControllerProvider.notifier)
        .currentUserOrNull
        ?.id;
    if (AppWsClient.instance.isConnected) {
      AppWsClient.instance.send('/app/chat.send', {
        'receiverId': widget.otherUserId,
        'content': content,
      });
    } else {
      await MessageRepository.send(widget.otherUserId, content);
    }
    setState(
      () => _messages.add(
        ChatMessage(
          id: 0,
          senderId: myId,
          senderName: 'You',
          receiverId: widget.otherUserId,
          content: content,
          system: false,
          read: true,
          createdAt: DateTime.now(),
        ),
      ),
    );
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final myId = ref
        .read(authControllerProvider.notifier)
        .currentUserOrNull
        ?.id;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.otherUserName),
        actions: [
          if (_roomId != null)
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ContractStatusScreen(roomId: _roomId!),
                ),
              ),
              child: const Text(
                'Contract',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final m = _messages[index];
                final mine = m.senderId == myId;
                return Align(
                  alignment: mine
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(10),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.7,
                    ),
                    decoration: BoxDecoration(
                      color: _bubbleColor(m, mine),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // yeu cau 1 (2026-07-16) - anh dinh kem (vd hoa don
                        // dien/nuoc H42) - truoc day chi gui text, khach
                        // khong nhan duoc anh.
                        if (m.imageUrl != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                AppConstants.fullUrl(m.imageUrl!),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        Text(
                          m.content,
                          style: TextStyle(color: _bubbleTextColor(m, mine)),
                        ),
                        Text(
                          DateFormat('HH:mm').format(m.createdAt),
                          style: TextStyle(
                            fontSize: 10,
                            color: _bubbleTimeColor(m, mine),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    decoration: const InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                IconButton(icon: const Icon(Icons.send), onPressed: _send),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
