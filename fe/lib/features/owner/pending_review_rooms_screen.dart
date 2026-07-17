import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/room.dart';
import '../../state/room_repository.dart';
import '../../shared/widgets/price_tag.dart';
import 'room_form_screen.dart';
import 'room_review_notification_screen.dart';

/// yeu cau 2/3 - "Phòng đang chờ duyệt": gom ca PENDING_REVIEW (AI kiem
/// duyet anh - yeu cau 2) va HIDDEN_BY_ADMIN/PENDING_ADMIN_REVIEW (admin an
/// do bao cao - yeu cau 3, dung chung 1 UI the phong nhu mo ta trong yeu cau 3).
class PendingReviewRoomsScreen extends StatefulWidget {
  const PendingReviewRoomsScreen({super.key});

  @override
  State<PendingReviewRoomsScreen> createState() =>
      _PendingReviewRoomsScreenState();
}

class _PendingReviewRoomsScreenState extends State<PendingReviewRoomsScreen> {
  List<Room> _rooms = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rooms = await RoomRepository.pending();
    if (mounted) {
      setState(() {
        _rooms = rooms;
        _loading = false;
      });
    }
  }

  Future<void> _cancel(Room room) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel room addition'),
        content: Text('Cancel adding room "${room.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cancel this room'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await RoomRepository.delete(room.id);
      _load();
    }
  }

  Future<void> _openDetail(Room room) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RoomFormScreen(room: room, resubmit: true),
      ),
    );
    _load();
  }

  Future<void> _openNotification(Room room) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RoomReviewNotificationScreen(room: room),
      ),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rooms pending approval')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rooms.isEmpty
          ? const Center(child: Text('No rooms pending approval.'))
          : ListView.builder(
              itemCount: _rooms.length,
              itemBuilder: (context, index) {
                final room = _rooms[index];
                final hasMessage = room.reviewMessage != null;
                final unread = hasMessage && !room.reviewMessageRead;
                return Card(
                  margin: const EdgeInsets.all(8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          room.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(room.address),
                        PriceTag(
                          price: room.price,
                          precomputedLabel: room.priceLabel,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            OutlinedButton(
                              onPressed: () => _openDetail(room),
                              child: const Text('View details'),
                            ),
                            OutlinedButton(
                              onPressed: () => _cancel(room),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.danger,
                              ),
                              child: const Text('Cancel'),
                            ),
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                ElevatedButton(
                                  onPressed: hasMessage
                                      ? () => _openNotification(room)
                                      : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: hasMessage
                                        ? AppColors.amber
                                        : null,
                                    foregroundColor: hasMessage
                                        ? Colors.white
                                        : null,
                                  ),
                                  child: const Text('View notice'),
                                ),
                                if (unread)
                                  const Positioned(
                                    right: -4,
                                    top: -4,
                                    child: CircleAvatar(
                                      radius: 9,
                                      backgroundColor: AppColors.danger,
                                      child: Text(
                                        '1',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
