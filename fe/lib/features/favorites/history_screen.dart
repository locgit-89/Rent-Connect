import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/contract.dart';
import '../../state/contract_repository.dart';
import '../../state/room_repository.dart';
import '../../shared/widgets/price_tag.dart';
import '../calling/call_screen.dart';
import '../map/map_screen.dart';
import '../messaging/chat_screen.dart';
import '../messaging/contract_status_screen.dart';

/// H16 - danh sach phong da/dang thue (giong H15 nhung khong co nut trai tim).
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Contract> _contracts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final contracts = await ContractRepository.myTenantContracts();
    if (mounted) {
      setState(() {
        _contracts = contracts;
        _loading = false;
      });
    }
  }

  Future<void> _openOnMap(Contract c) async {
    final room = await RoomRepository.detail(c.roomId);
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        // Yeu cau 7 (2026-07-15) - dang thue (ACTIVE) hien mau vang, da ket
        // thuc hien mau do nhu binh thuong (xem MapScreen.focusActive).
        builder: (_) =>
            MapScreen(focusRoom: room, focusActive: c.status == 'ACTIVE'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _contracts.isEmpty
          ? const Center(child: Text('Your rental history is empty.'))
          : ListView.builder(
              itemCount: _contracts.length,
              itemBuilder: (context, index) {
                final c = _contracts[index];
                return Card(
                  margin: const EdgeInsets.all(8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.roomTitle,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        // Yeu cau 2 - them dia chi de nhin truc quan hon.
                        Text(c.roomAddress, style: const TextStyle(color: AppColors.textSecondary)),
                        Text('Owner: ${c.ownerName}'),
                        Text.rich(
                          TextSpan(
                            text: 'Status: ',
                            style: DefaultTextStyle.of(context).style,
                            children: [
                              TextSpan(
                                text: c.status == 'ACTIVE'
                                    ? 'Renting'
                                    : 'Ended',
                                style: TextStyle(
                                  color: c.status == 'ACTIVE'
                                      ? Colors.green
                                      : Colors.red,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PriceTag(price: c.price),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.location_on),
                              onPressed: () => _openOnMap(c),
                            ),
                            IconButton(
                              icon: const Icon(Icons.call),
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => CallScreen(
                                    receiverId: c.ownerId,
                                    receiverName: c.ownerName,
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.message),
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ChatScreen(
                                    otherUserId: c.ownerId,
                                    otherUserName: c.ownerName,
                                    roomId: c.roomId,
                                  ),
                                ),
                              ),
                            ),
                            // Yeu cau 9 (2026-07-12) - xem hop dong (H27A/H27B).
                            IconButton(
                              icon: const Icon(Icons.description),
                              tooltip: 'View contract',
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ContractStatusScreen(roomId: c.roomId),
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
