import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../models/room.dart';
import '../../state/map_repository.dart';
import '../room/room_popup_sheet.dart';

/// H1G - danh sach cac phong trong 1 dia chi, xuat hien ben phai man hinh khi
/// bam vao 1 icon ngoi nha tren ban do (yeu cau 1+2, ap dung cho moi icon du
/// dia chi do co 1 hay nhieu phong). Bam ra ngoai vung danh sach nay (vao ban
/// do) se dong popup lai. Bam vao 1 the phong se mo H2 (RoomPopupSheet).
class AddressRoomsSheet extends StatefulWidget {
  final int addressId;

  const AddressRoomsSheet({super.key, required this.addressId});

  static Future<void> show(BuildContext context, int addressId) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'address-rooms',
      barrierColor: Colors.black.withValues(alpha: 0.3),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, _, _) => AddressRoomsSheet(addressId: addressId),
      transitionBuilder: (context, animation, _, child) {
        final offset = Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut));
        return SlideTransition(position: offset, child: child);
      },
    );
  }

  @override
  State<AddressRoomsSheet> createState() => _AddressRoomsSheetState();
}

class _AddressRoomsSheetState extends State<AddressRoomsSheet> {
  List<Room>? _rooms;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rooms = await MapRepository.roomsAtAddress(widget.addressId);
    if (mounted) setState(() => _rooms = rooms);
  }

  void _openRoom(Room room) {
    Navigator.of(context).pop();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RoomPopupSheet(roomId: room.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width * 0.78;
    final rooms = _rooms;
    return Align(
      alignment: Alignment.centerRight,
      child: GestureDetector(
        // Chan tap-through de bam ben trong vung popup khong lam dong popup.
        onTap: () {},
        child: Material(
          elevation: 8,
          color: Colors.white,
          child: SizedBox(
            width: width,
            height: double.infinity,
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 4, 4),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Room list',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: rooms == null
                        ? const Center(child: CircularProgressIndicator())
                        : rooms.isEmpty
                        ? const Center(child: Text('No rooms available'))
                        : ListView.separated(
                            padding: const EdgeInsets.all(12),
                            itemCount: rooms.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final room = rooms[index];
                              return _RoomCard(
                                room: room,
                                onTap: () => _openRoom(room),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  final Room room;
  final VoidCallback onTap;

  const _RoomCard({required this.room, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.divider),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    room.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    room.priceLabel,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: room.images.isEmpty
                  ? Container(
                      width: 64,
                      height: 64,
                      color: AppColors.background,
                      child: const Icon(Icons.image),
                    )
                  : Image.network(
                      AppConstants.fullUrl(room.images.first),
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
