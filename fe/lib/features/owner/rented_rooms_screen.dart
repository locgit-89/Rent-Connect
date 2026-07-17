import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/contract.dart';
import '../../models/room.dart';
import '../../state/contract_repository.dart';
import '../../state/room_repository.dart';
import '../../shared/widgets/price_tag.dart';
import '../../shared/widgets/rental_status_switch.dart';
import '../messaging/contract_detail_screen.dart';
import 'rent_form_screen.dart';
import 'utility_bill_screen.dart';

/// H37 - danh sach phong dang cho thue: gia han hop dong (yeu cau 6), xem hop
/// dong (yeu cau 10), gui thong bao tien nha (H42), tat cho thue (H41).
class RentedRoomsScreen extends StatefulWidget {
  const RentedRoomsScreen({super.key});

  @override
  State<RentedRoomsScreen> createState() => _RentedRoomsScreenState();
}

class _RentedRoomsScreenState extends State<RentedRoomsScreen> {
  List<MapEntry<Room, Contract>> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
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

  Future<void> _confirmEnd(Contract contract) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm'),
        content: Text(
          'Turn off "Rented" for room ${contract.roomTitle}? Tenant ${contract.tenantName} will receive a termination notice.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ContractRepository.end(contract.id);
      _load();
    }
  }

  bool _isExpired(Contract contract) =>
      contract.endDate != null && !contract.endDate!.isAfter(DateTime.now());

  /// Yeu cau 6 - bam "Gia han hop dong" (chi hien duoc khi da het han): hoi
  /// xac nhan truoc, Huy thi ket thuc hop dong ngay, Dong y thi mo lai H33
  /// dien san du lieu cu cua khach thue gan nhat.
  Future<void> _startRenewal(Room room, Contract contract) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm'),
        content: const Text('Are you sure you want to renew this contract?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Agree'),
          ),
        ],
      ),
    );
    if (ok == null) return;
    if (ok == false) {
      await ContractRepository.end(contract.id);
      _load();
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RentFormScreen(room: room, renewalContract: contract),
      ),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rented rooms')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
          ? const Center(child: Text('No rented rooms yet.'))
          : ListView.builder(
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final room = _items[index].key;
                final contract = _items[index].value;
                final expired = _isExpired(contract);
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
                        Text('Tenant: ${contract.tenantName}'),
                        PriceTag(price: contract.price),
                        Wrap(
                          spacing: 8,
                          children: [
                            // Yeu cau 1 (2026-07-16) - to mau do khi da het
                            // han de chu nha de nhan biet ngay.
                            TextButton(
                              onPressed: expired
                                  ? () => _startRenewal(room, contract)
                                  : null,
                              child: Text(
                                'Renew contract',
                                style: TextStyle(
                                  color: expired ? AppColors.danger : null,
                                  fontWeight: expired
                                      ? FontWeight.bold
                                      : null,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ContractDetailScreen.readOnly(
                                    contract: contract,
                                  ),
                                ),
                              ),
                              child: const Text('View contract'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context)
                                  .push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          UtilityBillScreen(contract: contract),
                                    ),
                                  )
                                  .then((_) => _load()),
                              child: const Text('Send notice'),
                            ),
                            RentalStatusSwitch(
                              status: RentalStatus.rented,
                              onToggleOff: () => _confirmEnd(contract),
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
