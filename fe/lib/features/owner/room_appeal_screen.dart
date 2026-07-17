import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/app_theme.dart';
import '../../shared/utils/app_notice.dart';
import '../../state/room_repository.dart';
import '../../state/upload_repository.dart';

/// 2026-07-16 - chu nha "khieu nai" phan hoi lai 1 thong bao cua admin ve
/// phong cua minh (mo tu popup "Thong bao tu admin" tren the phong, nut
/// "Khieu nai"). O nhap noi dung (bat buoc) + 1 anh minh chung (khong bat
/// buoc), nut "Gui"/"Huy".
class RoomAppealScreen extends StatefulWidget {
  final int roomId;
  final String roomTitle;

  const RoomAppealScreen({
    super.key,
    required this.roomId,
    required this.roomTitle,
  });

  @override
  State<RoomAppealScreen> createState() => _RoomAppealScreenState();
}

class _RoomAppealScreenState extends State<RoomAppealScreen> {
  final _contentController = TextEditingController();
  String? _imagePath;
  bool _sending = false;

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file != null) setState(() => _imagePath = file.path);
  }

  Future<void> _send() async {
    if (_contentController.text.trim().isEmpty) return;
    setState(() => _sending = true);
    try {
      String? imageUrl;
      if (_imagePath != null) {
        imageUrl = await uploadFile(_imagePath!, 'appeal');
      }
      await RoomRepository.submitAppeal(
        widget.roomId,
        content: _contentController.text.trim(),
        imageUrl: imageUrl,
      );
      if (!mounted) return;
      showAppNotice(context, 'Khiếu nại đã được gửi tới quản trị viên');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      showAppNotice(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Khiếu nại')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Phòng: ${widget.roomTitle}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _contentController,
              onChanged: (_) => setState(() {}),
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Nội dung khiếu nại',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 140,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.divider),
                ),
                child: _imagePath == null
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_a_photo, color: AppColors.textSecondary),
                            SizedBox(height: 4),
                            Text(
                              'Thêm hình ảnh minh chứng (không bắt buộc)',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(_imagePath!),
                          fit: BoxFit.cover,
                          width: double.infinity,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _sending
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Hủy'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed:
                        _sending || _contentController.text.trim().isEmpty
                        ? null
                        : _send,
                    child: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Gửi'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
