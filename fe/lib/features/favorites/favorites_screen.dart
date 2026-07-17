import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/room.dart';
import '../../state/favorite_repository.dart';
import '../../shared/widgets/price_tag.dart';
import '../calling/call_screen.dart';
import '../map/map_screen.dart';
import '../messaging/chat_screen.dart';

/// H15 - danh sach phong yeu thich: Dinh vi (H19), tim vang (bo yeu thich), goi dien (H25), nhan tin (H26).
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<Room> _rooms = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rooms = await FavoriteRepository.list();
    if (mounted) {
      setState(() {
        _rooms = rooms;
        _loading = false;
      });
    }
  }

  Future<void> _removeFavorite(Room room) async {
    await FavoriteRepository.remove(room.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rooms.isEmpty
          ? const Center(child: Text('Your favorites list is empty.'))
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
                        Text(room.address),
                        PriceTag(
                          price: room.price,
                          precomputedLabel: room.priceLabel,
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.location_on),
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => MapScreen(focusRoom: room),
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.favorite,
                                color: AppColors.danger,
                              ),
                              onPressed: () => _removeFavorite(room),
                            ),
                            IconButton(
                              icon: const Icon(Icons.call),
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => CallScreen(
                                    receiverId: room.ownerId,
                                    receiverName: room.ownerName,
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.message),
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ChatScreen(
                                    otherUserId: room.ownerId,
                                    otherUserName: room.ownerName,
                                    roomId: room.id,
                                  ),
                                ),
                              ),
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
