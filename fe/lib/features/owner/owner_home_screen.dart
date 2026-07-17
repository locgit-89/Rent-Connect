import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_theme.dart';
import '../../models/address.dart';
import '../../models/contract.dart';
import '../../models/room.dart';
import '../../state/address_repository.dart';
import '../../state/auth_provider.dart';
import '../../state/contract_repository.dart';
import '../../state/room_repository.dart';
import '../../state/unread_messages_provider.dart';
import '../../shared/widgets/price_tag.dart';
import '../../shared/widgets/rental_status_switch.dart';
import '../calling/call_screen.dart';
import '../calling/calls_history_screen.dart';
import '../messaging/contract_detail_screen.dart';
import '../messaging/messages_inbox_screen.dart';
import 'manage_screen.dart';
import 'owner_verification_screen.dart';
import 'rent_form_screen.dart';
import 'room_appeal_screen.dart';
import 'room_form_screen.dart';
import 'utility_bill_screen.dart';

/// H11A (chua co phong) / H11B (da co phong) / H11C (cho xac nhan, nen do).
class OwnerHomeScreen extends ConsumerStatefulWidget {
  const OwnerHomeScreen({super.key});

  @override
  ConsumerState<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends ConsumerState<OwnerHomeScreen> {
  List<Room> _rooms = [];
  List<Address> _addresses = [];
  int? _selectedAddressId;
  Map<int, ContractTemp> _pendingByRoom = {};
  Map<int, Contract> _activeContractByRoom = {};
  bool _loading = true;
  int _navIndex = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rooms = await RoomRepository.mine();
    final addresses = await AddressRepository.mine();
    final temps = await ContractRepository.myPendingTemps();
    final rentedRooms = rooms.where((r) => r.status == 'RENTED');
    final contractEntries = await Future.wait(
      rentedRooms.map((r) async {
        final contract = await ContractRepository.activeContractOfRoom(r.id);
        return MapEntry(r.id, contract);
      }),
    );
    if (mounted) {
      setState(() {
        _rooms = rooms;
        _addresses = addresses;
        _pendingByRoom = {for (final t in temps) t.roomId: t};
        _activeContractByRoom = {
          for (final e in contractEntries)
            if (e.value != null) e.key: e.value!,
        };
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

  Future<void> _cancelPending(ContractTemp temp) async {
    await ContractRepository.cancelTemp(temp.id);
    _load();
  }

  /// 2026-07-16 (sua loi "chu nha khong nhan duoc thong bao cua admin") -
  /// truoc day room.reviewMessage chi duoc hien o cac man hinh "dang cho
  /// duyet" (PENDING_REVIEW/PENDING_ADMIN_REVIEW) - neu admin bam "Gui thong
  /// bao" (yeu cau 3) cho 1 phong dang AVAILABLE/RENTED binh thuong thi
  /// reviewMessage van duoc luu nhung KHONG co UI nao hien no ca, chu nha
  /// khong bao gio thay duoc. Them nut nay vao MOI the phong (bat ke status)
  /// de luon hien thi khi co thong bao.
  Future<void> _showAdminNotification(Room room) async {
    final action = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Thông báo từ quản trị viên'),
        content: Text(room.reviewMessage ?? ''),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('close'),
            child: const Text('Đóng'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('appeal'),
            child: const Text('Khiếu nại'),
          ),
        ],
      ),
    );
    if (!room.reviewMessageRead) {
      await RoomRepository.markReviewRead(room.id);
    }
    if (action == 'appeal') {
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              RoomAppealScreen(roomId: room.id, roomTitle: room.title),
        ),
      );
    }
    _load();
  }

  /// Yeu cau 11 - chu nha sua lai hop dong dang "Cho xac nhan": bao backend
  /// biet dang sua (chan khach bam Xac nhan) roi mo lai H33 dien san du lieu
  /// cu, sua xong bam Luu se gui lai cho khach xac nhan.
  Future<void> _editPendingContract(Room room, ContractTemp temp) async {
    await ContractRepository.startEdit(temp.id);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RentFormScreen(room: room, editTemp: temp),
      ),
    );
    _load();
  }

  bool _isExpired(Contract contract) =>
      contract.endDate != null && !contract.endDate!.isAfter(DateTime.now());

  /// Yeu cau 6 - giong logic o rented_rooms_screen.dart (H37).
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

  /// H41 - pop-up xac nhan tat nut "Da cho thue".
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

  int _manageEpoch = 0;
  int _messagesEpoch = 0;
  int _callsEpoch = 0;

  Future<void> _onAddRoomTap() async {
    // yeu cau 1 (2026-07-15) - bat buoc xac thuc chu nha (mock eKYC) truoc
    // khi duoc dang phong lan dau. Backend cung chan lai (RoomService.createRoom),
    // day chi la dieu huong UX truoc khi goi API.
    final me = ref.read(authControllerProvider.notifier).currentUserOrNull;
    if (me != null && !me.ownerVerified) {
      final verified = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const OwnerVerificationScreen()),
      );
      if (verified != true) return;
    }
    if (!mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const RoomFormScreen()));
    _load();
    setState(() => _navIndex = 0);
  }

  void _onNavTap(int index) {
    if (index == 2) {
      // "Them" la luong rieng (H28), khong phai tab hien noi dung tai cho.
      _onAddRoomTap();
      return;
    }
    setState(() {
      _navIndex = index;
      // Buoc IndexedStack remount (initState/_load lai) dung luc chuyen den
      // tab nay, tranh hien du lieu cu da nap tu lan dau mount (Loi 1/Loi 3).
      if (index == 1) _manageEpoch++;
      if (index == 3) _messagesEpoch++;
      if (index == 4) _callsEpoch++;
    });
  }

  // Yeu cau 8 (H11B) - danh sach phong loc theo nha dang chon o carousel.
  List<Room> get _filteredRooms => _selectedAddressId == null
      ? _rooms
      : _rooms.where((r) => r.addressId == _selectedAddressId).toList();

  /// Yeu cau 8 - carousel truot ngang cac ten nha, bam vao 1 ten nha se loc
  /// danh sach phong ben duoi chi con phong thuoc nha do.
  Widget _buildAddressCarousel() {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(
              label: const Text('All'),
              selected: _selectedAddressId == null,
              onSelected: (_) => setState(() => _selectedAddressId = null),
            ),
          ),
          ..._addresses.map(
            (a) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: Text(a.label),
                selected: _selectedAddressId == a.id,
                onSelected: (_) => setState(
                  () => _selectedAddressId = _selectedAddressId == a.id
                      ? null
                      : a.id,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roomCard(Room room) {
    final pendingTemp = _pendingByRoom[room.id];
    final isPending =
        room.status == 'PENDING_CONFIRMATION' && pendingTemp != null;
    final isRented = room.status == 'RENTED';
    final activeContract = _activeContractByRoom[room.id];

    return Card(
      margin: const EdgeInsets.all(8),
      color: isPending ? AppColors.dangerSurface : null,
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
            PriceTag(price: room.price, precomputedLabel: room.priceLabel),
            Text('Status: ${_statusLabel(room.status)}'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // 2026-07-16 - nut nay hien voi MOI status mien reviewMessage
                // con ton tai, khong chi rieng cac status "dang cho duyet".
                if (room.reviewMessage != null)
                  TextButton.icon(
                    onPressed: () => _showAdminNotification(room),
                    icon: Icon(
                      Icons.campaign,
                      color: room.reviewMessageRead
                          ? AppColors.textSecondary
                          : AppColors.danger,
                    ),
                    label: Text(
                      'Thông báo từ admin',
                      style: TextStyle(
                        color: room.reviewMessageRead
                            ? AppColors.textSecondary
                            : AppColors.danger,
                      ),
                    ),
                  ),
                if (room.status == 'AVAILABLE') ...[
                  TextButton(
                    onPressed: () => Navigator.of(context)
                        .push(
                          MaterialPageRoute(
                            builder: (_) => RoomFormScreen(room: room),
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
                ],
                // yeu cau 6 - phong bi quan tri vien vo hieu hoa vinh vien:
                // khong con nut "cho thue" (an ben duoi, chi AVAILABLE moi co),
                // chi con the xoa han.
                if (room.status == 'DISABLED')
                  TextButton(
                    onPressed: () => _delete(room),
                    child: const Text(
                      'Delete',
                      style: TextStyle(color: AppColors.danger),
                    ),
                  ),
                if (isPending) ...[
                  TextButton.icon(
                    icon: const Icon(Icons.call),
                    label: const Text('Call'),
                    onPressed: pendingTemp.tenantId == null
                        ? null
                        : () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => CallScreen(
                                receiverId: pendingTemp.tenantId!,
                                receiverName: pendingTemp.tenantName,
                              ),
                            ),
                          ),
                  ),
                  // Yeu cau 11 - sua lai hop dong dang cho khach xac nhan.
                  TextButton(
                    onPressed: () => _editPendingContract(room, pendingTemp),
                    child: const Text('Edit contract'),
                  ),
                ],
                if (isRented && activeContract != null) ...[
                  // Yeu cau 6 - thay "Sua thong tin" (H43) bang "Gia han hop
                  // dong", chi bam duoc khi hop dong da het han.
                  // Yeu cau 1 (2026-07-16) - to mau do khi da het han de chu
                  // nha de nhan biet ngay, khong phai doi den luc mo the moi thay.
                  TextButton(
                    onPressed: _isExpired(activeContract)
                        ? () => _startRenewal(room, activeContract)
                        : null,
                    child: Text(
                      'Renew contract',
                      style: TextStyle(
                        color: _isExpired(activeContract)
                            ? AppColors.danger
                            : null,
                        fontWeight: _isExpired(activeContract)
                            ? FontWeight.bold
                            : null,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context)
                        .push(
                          MaterialPageRoute(
                            builder: (_) =>
                                UtilityBillScreen(contract: activeContract),
                          ),
                        )
                        .then((_) => _load()),
                    child: const Text('Send notice'),
                  ),
                  // Nang cap 3 (2026-07-14) - xem hop dong ngay tu the phong
                  // dang cho thue (khong chi tu man hinh H37 rieng).
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            ContractDetailScreen.readOnly(contract: activeContract),
                      ),
                    ),
                    child: const Text('View contract'),
                  ),
                ],
                if (room.status == 'AVAILABLE')
                  RentalStatusSwitch(
                    status: RentalStatus.available,
                    onToggleOn: () => Navigator.of(context)
                        .push(
                          MaterialPageRoute(
                            builder: (_) => RentFormScreen(room: room),
                          ),
                        )
                        .then((_) => _load()),
                  ),
                if (isPending)
                  RentalStatusSwitch(
                    status: RentalStatus.pending,
                    onToggleOff: () => _cancelPending(pendingTemp),
                  ),
                if (isRented && activeContract != null)
                  RentalStatusSwitch(
                    status: RentalStatus.rented,
                    onToggleOff: () => _confirmEnd(activeContract),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'AVAILABLE':
        return 'Available';
      case 'PENDING_CONFIRMATION':
        return 'Awaiting tenant confirmation';
      case 'DISABLED':
        return 'Disabled';
      default:
        return 'Rented';
    }
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = ref.watch(unreadMessagesProvider);
    final missedCalls = ref.watch(missedCallsProvider);
    return Scaffold(
      // Loi 5 - khong dat AppBar co dinh o day nua: tab 0 tu boc Scaffold+AppBar
      // rieng ben duoi, cac tab con lai (Quan ly/Tin nhan/Cuoc goi) da tu co
      // AppBar cua chinh chung, dat AppBar o day se bi trung 2 tieu de.
      body: IndexedStack(
        index: _navIndex,
        children: [
          Scaffold(
            appBar: AppBar(
              title: const Text('Owner'),
              leading: BackButton(onPressed: () => Navigator.of(context).pop()),
            ),
            body: _loading
                ? const Center(child: CircularProgressIndicator())
                : _rooms.isEmpty
                ? const Center(child: Text('No rooms yet.'))
                : Column(
                    children: [
                      if (_addresses.length > 1) _buildAddressCarousel(),
                      Expanded(
                        child: ListView(
                          children: _filteredRooms.map(_roomCard).toList(),
                        ),
                      ),
                    ],
                  ),
          ),
          ManageScreen(key: ValueKey('manage-$_manageEpoch')),
          const SizedBox.shrink(), // "Them" luon push route rieng, khong hien o day
          MessagesInboxScreen(key: ValueKey('messages-$_messagesEpoch')),
          CallsHistoryScreen(key: ValueKey('calls-$_callsEpoch')),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _navIndex,
        onTap: _onNavTap,
        type: BottomNavigationBarType.fixed,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Rooms',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Manage',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.add_circle),
            label: 'Add',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              label: Text('$unreadCount'),
              isLabelVisible: unreadCount > 0,
              backgroundColor: Colors.red,
              child: const Icon(Icons.message),
            ),
            label: 'Messages',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              label: Text('$missedCalls'),
              isLabelVisible: missedCalls > 0,
              backgroundColor: Colors.red,
              child: const Icon(Icons.call),
            ),
            label: 'Calls',
          ),
        ],
      ),
    );
  }
}
