import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../shared/utils/app_notice.dart';
import '../../state/comment_repository.dart';

/// H14B - bao cao phong vi pham (hinh phan cam, bao luc, vi pham phap luat...).
class ReportRoomScreen extends StatefulWidget {
  final int roomId;

  const ReportRoomScreen({super.key, required this.roomId});

  @override
  State<ReportRoomScreen> createState() => _ReportRoomScreenState();
}

class _ReportRoomScreenState extends State<ReportRoomScreen> {
  final _reasonController = TextEditingController();
  bool _sending = false;

  Future<void> _send() async {
    if (_reasonController.text.trim().isEmpty) return;
    setState(() => _sending = true);
    await CommentRepository.reportRoom(
      widget.roomId,
      _reasonController.text.trim(),
    );
    if (!mounted) return;
    showAppNotice(context, 'Report sent to admin for review');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report violation')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Please report this room if it posts offensive, violent or illegal images. Examples:\n- Photos that are not of the actual room.\n- Violent imagery.\n- Pornographic imagery.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reasonController,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Describe the violation',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: _sending ? null : _send,
              child: const Text(
                'Report',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
