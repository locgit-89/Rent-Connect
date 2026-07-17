import 'package:flutter/material.dart';

import '../../models/contract.dart';
import '../../models/room.dart';
import '../../state/contract_repository.dart';
import '../../state/room_repository.dart';
import '../calling/call_screen.dart';
import '../messaging/chat_screen.dart';
import 'broadcast_screen.dart';

/// H39 - danh sach khach dang thue + nut "Nhan tin cho tat ca" (H46).
class TenantsScreen extends StatefulWidget {
  const TenantsScreen({super.key});

  @override
  State<TenantsScreen> createState() => _TenantsScreenState();
}

class _TenantsScreenState extends State<TenantsScreen> {
  List<MapEntry<Room, Contract>> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rooms = (await RoomRepository.mine())
        .where((r) => r.status == 'RENTED')
        .toList();
    final items = <MapEntry<Room, Contract>>[];
    for (final room in rooms) {
      final contract = await ContractRepository.activeContractOfRoom(room.id);
      if (contract != null) items.add(MapEntry(room, contract));
    }
    if (mounted) {
      setState(() {
        _items = items;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Current tenants')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: _items.isEmpty
                      ? const Center(
                          child: Text('No current tenants.'),
                        )
                      : ListView.builder(
                          itemCount: _items.length,
                          itemBuilder: (context, index) {
                            final room = _items[index].key;
                            final contract = _items[index].value;
                            return ListTile(
                              title: Text(contract.tenantName),
                              subtitle: Text('Room: ${room.title}'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.call),
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => CallScreen(
                                          receiverId: contract.tenantId,
                                          receiverName: contract.tenantName,
                                        ),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.message),
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => ChatScreen(
                                          otherUserId: contract.tenantId,
                                          otherUserName: contract.tenantName,
                                          roomId: room.id,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const BroadcastScreen(),
                      ),
                    ),
                    child: const Text('Message all tenants'),
                  ),
                ),
              ],
            ),
    );
  }
}
