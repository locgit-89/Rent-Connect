import 'package:flutter/material.dart';

import '../../state/message_repository.dart';

/// H46 - chu nha gui thong bao chung cho tat ca khach dang thue.
class BroadcastScreen extends StatefulWidget {
  const BroadcastScreen({super.key});

  @override
  State<BroadcastScreen> createState() => _BroadcastScreenState();
}

class _BroadcastScreenState extends State<BroadcastScreen> {
  final _contentController = TextEditingController();
  bool _sending = false;

  Future<void> _send() async {
    if (_contentController.text.trim().isEmpty) return;
    setState(() => _sending = true);
    await MessageRepository.broadcast(_contentController.text.trim());
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Announcement')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _contentController,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Message content',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _sending ? null : _send,
              child: const Text('Send'),
            ),
          ],
        ),
      ),
    );
  }
}
