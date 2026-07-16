import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/contract.dart';
import '../../state/contract_repository.dart';
import '../../state/room_repository.dart';
import '../../shared/widgets/price_tag.dart';
import '../../shared/widgets/rental_status_switch.dart';
import '../calling/call_screen.dart';
import 'rent_form_screen.dart';

/// H36B - danh sach yeu cau hop dong (CREATE/AMEND) dang cho khach xac nhan.
class PendingRoomsScreen extends StatefulWidget {
  const PendingRoomsScreen({super.key});

  @override
  State<PendingRoomsScreen> createState() => _PendingRoomsScreenState();
}

class _PendingRoomsScreenState extends State<PendingRoomsScreen> {
  List<ContractTemp> _temps = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final temps = await ContractRepository.myPendingTemps();
    if (mounted) {
      setState(() {
        _temps = temps;
        _loading = false;
      });
    }
  }

  Future<void> _cancel(ContractTemp t) async {
    await ContractRepository.cancelTemp(t.id);
    _load();
  }

  /// Yeu cau 11 - sua lai hop dong dang "Cho xac nhan" (chi ap dung cho
  /// actionType CREATE - xem ContractService.startEdit o backend).
  Future<void> _edit(ContractTemp t) async {
    if (t.actionType != 'CREATE') return;
    final room = await RoomRepository.detail(t.roomId);
    await ContractRepository.startEdit(t.id);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RentFormScreen(room: room, editTemp: t),
      ),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Unconfirmed rooms')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _temps.isEmpty
          ? const Center(child: Text('No requests pending confirmation.'))
          : ListView.builder(
              itemCount: _temps.length,
              itemBuilder: (context, index) {
                final t = _temps[index];
                return Card(
                  margin: const EdgeInsets.all(8),
                  color: AppColors.dangerSurface,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.roomTitle,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text('Tenant: ${t.tenantName} - ${t.tenantPhone}'),
                        Text(
                          t.actionType == 'CREATE'
                              ? 'New contract'
                              : 'Contract amendment request',
                        ),
                        PriceTag(price: t.price),
                        Row(
                          children: [
                            if (t.tenantId != null)
                              TextButton.icon(
                                icon: const Icon(Icons.call),
                                label: const Text('Call'),
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => CallScreen(
                                      receiverId: t.tenantId!,
                                      receiverName: t.tenantName,
                                    ),
                                  ),
                                ),
                              ),
                            if (t.actionType == 'CREATE')
                              TextButton(
                                onPressed: () => _edit(t),
                                child: const Text('Edit contract'),
                              ),
                            RentalStatusSwitch(
                              status: RentalStatus.pending,
                              onToggleOff: () => _cancel(t),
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
