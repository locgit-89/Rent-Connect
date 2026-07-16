import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/comment.dart';
import '../../models/room.dart';
import '../../state/comment_repository.dart';
import '../../state/room_repository.dart';
import '../../shared/widgets/price_tag.dart';
import '../../shared/widgets/star_rating.dart';
import 'report_room_screen.dart';

/// H3 (vuot len tu H2) / H14 (vuot len tu H13) - chi tiet phong, comment read-only.
class RoomDetailScreen extends StatefulWidget {
  final int roomId;

  const RoomDetailScreen({super.key, required this.roomId});

  @override
  State<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends State<RoomDetailScreen> {
  Room? _room;
  List<RoomComment> _comments = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final room = await RoomRepository.detail(widget.roomId);
    final comments = await CommentRepository.list(widget.roomId);
    if (mounted) {
      setState(() {
        _room = room;
        _comments = comments;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final room = _room;
    return NotificationListener<OverscrollNotification>(
      onNotification: (notification) {
        // Vuot xuong khi da o dinh danh sach (overscroll am) -> quay lai H2/H13.
        if (notification.overscroll < -6) {
          Navigator.of(context).pop();
        }
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(room?.title ?? ''),
          actions: [
            IconButton(
              icon: const Icon(Icons.flag, color: AppColors.danger),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ReportRoomScreen(roomId: widget.roomId),
                ),
              ),
            ),
          ],
        ),
        body: room == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    room.title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text('Owner: ${room.ownerName}'),
                  if (room.area != null) Text('Area: ${room.area} m2'),
                  Text('Address: ${room.address}'),
                  const SizedBox(height: 8),
                  PriceTag(
                    price: room.price,
                    precomputedLabel: room.priceLabel,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      StarRating(
                        value: room.avgRating,
                        readOnly: true,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${room.avgRating.toStringAsFixed(1)} (${room.ratingCount} ratings)',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (room.description != null) Text(room.description!),
                  const Divider(height: 32),
                  const Text(
                    'Comments',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ..._comments.map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.userName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(c.content),
                            ...c.replies.map(
                              (r) => Padding(
                                padding: const EdgeInsets.only(
                                  left: 24,
                                  top: 4,
                                ),
                                child: Text('${r.userName}: ${r.content}'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Swipe down to go back and comment.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
