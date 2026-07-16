import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/room.dart';
import '../../state/room_repository.dart';

/// yeu cau 2/3 - "trang chi tiết" mo tu nut "Xem thông báo" trong the phong
/// dang cho duyet: hien noi dung canh bao (AI tu choi anh - yeu cau 2, hoac
/// admin an phong - yeu cau 3) va danh dau da doc, cho phep quay lai the sua
/// lai thong tin (field chi mo khoa sau khi da doc thong bao nay).
class RoomReviewNotificationScreen extends StatefulWidget {
  final Room room;

  const RoomReviewNotificationScreen({super.key, required this.room});

  @override
  State<RoomReviewNotificationScreen> createState() =>
      _RoomReviewNotificationScreenState();
}

class _RoomReviewNotificationScreenState
    extends State<RoomReviewNotificationScreen> {
  @override
  void initState() {
    super.initState();
    RoomRepository.markReviewRead(widget.room.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Review notice')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.room.title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.amberSurface,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                widget.room.reviewMessage ?? 'No notice available.',
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Please go back to the room card, tap "View details" to update the information as instructed above, then save.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back'),
            ),
          ],
        ),
      ),
    );
  }
}
