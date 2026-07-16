import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/message.dart';
import '../../state/message_repository.dart';

/// Man hinh doc-only cho tin nhan he thong khong gan duoc nguoi gui tu nhien
/// (vd canh bao Admin xoa phong vi pham - xem AdminService.resolveRoomReport).
/// Mo tu MessagesInboxScreen khi bam vao the "He thong" (otherUserId == 0).
class SystemMessagesScreen extends StatefulWidget {
  const SystemMessagesScreen({super.key});

  @override
  State<SystemMessagesScreen> createState() => _SystemMessagesScreenState();
}

class _SystemMessagesScreenState extends State<SystemMessagesScreen> {
  List<ChatMessage> _messages = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final messages = await MessageRepository.systemOnly();
    if (mounted) {
      setState(() {
        _messages = messages;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('System notifications')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _messages.isEmpty
          ? const Center(child: Text('No notifications yet.'))
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final m = _messages[index];
                return ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(m.content),
                  subtitle: Text(DateFormat('dd/MM/yyyy HH:mm').format(m.createdAt)),
                );
              },
            ),
    );
  }
}
