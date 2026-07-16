import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/room.dart';
import '../../state/room_repository.dart';
import '../../shared/widgets/price_tag.dart';
import '../../shared/widgets/rental_status_switch.dart';
import 'rent_form_screen.dart';
import 'room_form_screen.dart';

/// H38 - danh sach phong trong: sua, xoa, bat "Da cho thue".
class EmptyRoomsScreen extends StatefulWidget {
  const EmptyRoomsScreen({super.key});

  @override
  State<EmptyRoomsScreen> createState() => _EmptyRoomsScreenState();
}

class _EmptyRoomsScreenState extends State<EmptyRoomsScreen> {
  List<Room> _rooms = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rooms = (await RoomRepository.mine())
        .where((r) => r.status == 'AVAILABLE')
        .toList();
    if (mounted) {
      setState(() {
        _rooms = rooms;
        _loading = false;
      });
    }
  }

  Future<void> _delete(Room room) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete room'),
        content: Text('Delete room "${room.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await RoomRepository.delete(room.id);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vacant rooms')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: _rooms.length,
              itemBuilder: (context, index) {
                final room = _rooms[index];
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
                        PriceTag(
                          price: room.price,
                          precomputedLabel: room.priceLabel,
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            TextButton(
                              onPressed: () => Navigator.of(context)
                                  .push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          RoomFormScreen(room: room),
                                    ),
                                  )
                                  .then((_) => _load()),
                              child: const Text('Edit'),
                            ),
                            TextButton(
                              onPressed: () => _delete(room),
                              child: const Text(
                                'Delete',
                                style: TextStyle(color: AppColors.danger),
                              ),
                            ),
                            RentalStatusSwitch(
                              status: RentalStatus.available,
                              onToggleOn: () => Navigator.of(context)
                                  .push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          RentFormScreen(room: room),
                                    ),
                                  )
                                  .then((_) => _load()),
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
