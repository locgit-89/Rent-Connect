import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/room.dart';
import '../../shared/widgets/price_tag.dart';
import '../../state/room_repository.dart';
import 'empty_rooms_screen.dart';
import 'owner_settings_screen.dart';
import 'pending_review_rooms_screen.dart';
import 'pending_rooms_screen.dart';
import 'rented_rooms_screen.dart';
import 'tenants_screen.dart';

/// H36 - trang quan ly: thong ke tong quan + dieu huong toi H36B/H37/H38/H39/H40.
class ManageScreen extends StatefulWidget {
  const ManageScreen({super.key});

  @override
  State<ManageScreen> createState() => _ManageScreenState();
}

class _ManageScreenState extends State<ManageScreen> {
  List<Room> _rooms = [];
  List<Room> _pendingReview = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rooms = await RoomRepository.mine();
    final pendingReview = await RoomRepository.pending();
    if (mounted) {
      setState(() {
        _rooms = rooms;
        _pendingReview = pendingReview;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final rented = _rooms.where((r) => r.status == 'RENTED').length;
    final empty = _rooms.where((r) => r.status == 'AVAILABLE').length;
    final pending = _rooms
        .where((r) => r.status == 'PENDING_CONFIRMATION')
        .length;
    final revenue = _rooms
        .where((r) => r.status == 'RENTED')
        .fold<num>(0, (sum, r) => sum + r.price);

    return Scaffold(
      appBar: AppBar(title: const Text('Manage')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 2,
                  children: [
                    _statTile('Rented', '$rented'),
                    _statTile('Vacant', '$empty'),
                    _statTile('Total rooms', '${_rooms.length}'),
                    _statTile(
                      'Estimated monthly revenue',
                      '${formatPriceShort(revenue)}đ',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.hourglass_top),
                  title: const Text('Unconfirmed rooms'),
                  trailing: pending > 0
                      ? CircleAvatar(
                          radius: 10,
                          backgroundColor: AppColors.danger,
                          child: Text(
                            '$pending',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                            ),
                          ),
                        )
                      : null,
                  onTap: () => Navigator.of(context)
                      .push(
                        MaterialPageRoute(
                          builder: (_) => const PendingRoomsScreen(),
                        ),
                      )
                      .then((_) => _load()),
                ),
                ListTile(
                  leading: const Icon(Icons.pending_actions),
                  title: const Text('Rooms pending approval'),
                  trailing:
                      _pendingReview.where(
                        (r) => r.reviewMessage != null && !r.reviewMessageRead,
                      ).isNotEmpty
                      ? CircleAvatar(
                          radius: 10,
                          backgroundColor: AppColors.danger,
                          child: Text(
                            '${_pendingReview.where((r) => r.reviewMessage != null && !r.reviewMessageRead).length}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                            ),
                          ),
                        )
                      : null,
                  onTap: () => Navigator.of(context)
                      .push(
                        MaterialPageRoute(
                          builder: (_) => const PendingReviewRoomsScreen(),
                        ),
                      )
                      .then((_) => _load()),
                ),
                ListTile(
                  leading: const Icon(Icons.vpn_key),
                  title: const Text('Rented rooms list'),
                  onTap: () => Navigator.of(context)
                      .push(
                        MaterialPageRoute(
                          builder: (_) => const RentedRoomsScreen(),
                        ),
                      )
                      .then((_) => _load()),
                ),
                ListTile(
                  leading: const Icon(Icons.meeting_room),
                  title: const Text('Vacant rooms list'),
                  onTap: () => Navigator.of(context)
                      .push(
                        MaterialPageRoute(
                          builder: (_) => const EmptyRoomsScreen(),
                        ),
                      )
                      .then((_) => _load()),
                ),
                ListTile(
                  leading: const Icon(Icons.people),
                  title: const Text('Current tenants list'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TenantsScreen()),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.settings),
                  title: const Text('Billing settings'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const OwnerSettingsScreen(),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _statTile(String label, String value) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
