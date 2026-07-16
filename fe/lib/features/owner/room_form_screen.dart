import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../models/address.dart';
import '../../models/room.dart';
import '../../shared/utils/number_input.dart';
import '../../shared/widgets/amenity_toggle.dart';
import '../../state/address_repository.dart';
import '../../state/room_repository.dart';
import '../../state/upload_repository.dart';
import 'address_form_screen.dart';
import 'owner_settings_screen.dart';

const int _addNewAddressOptionValue = -1;

/// H28 (them phong, room=null) / H29 (sua phong, room!=null) / yeu cau 2+3
/// (resubmit=true - sua lai phong dang PENDING_REVIEW/HIDDEN_BY_ADMIN tu
/// trang "Phong dang cho duyet"). Khi resubmit=true va phong chua doc thong
/// bao (room.reviewMessageRead=false) thi TOAN BO field la read-only, chi mo
/// khoa sau khi chu nha da mo "Xem thong bao" (RoomReviewNotificationScreen).
class RoomFormScreen extends StatefulWidget {
  final Room? room;
  final bool resubmit;

  const RoomFormScreen({super.key, this.room, this.resubmit = false});

  @override
  State<RoomFormScreen> createState() => _RoomFormScreenState();
}

class _RoomFormScreenState extends State<RoomFormScreen> {
  late final _titleController = TextEditingController(
    text: widget.room?.title ?? '',
  );
  late final _descController = TextEditingController(
    text: widget.room?.description ?? '',
  );
  late final _areaController = TextEditingController(
    text: numToDecimalFieldText(widget.room?.area),
  );
  late final _priceController = TextEditingController(
    text: numToFieldText(widget.room?.price),
  );

  List<Address> _addresses = [];
  Address? _selectedAddress;
  bool _loadingAddresses = true;
  bool _wifi = false;
  bool _kitchen = false;
  bool _balcony = false;
  List<String> _images = [];
  bool _saving = false;
  // Yeu cau 9 - chan trung ten phong trong cung 1 dia chi (lop UX, backend
  // van la lop chan that su o RoomService).
  List<Room> _myRooms = [];

  /// yeu cau 2/3 - xem javadoc widget: chi read-only khi dang resubmit VA
  /// chua doc thong bao (an toan mac dinh: room=null nghia la them moi,
  /// khong bao gio read-only).
  bool get _readOnly =>
      widget.resubmit && widget.room != null && !widget.room!.reviewMessageRead;

  @override
  void initState() {
    super.initState();
    final r = widget.room;
    if (r != null) {
      _wifi = r.hasWifi;
      _kitchen = r.hasKitchen;
      _balcony = r.hasBalcony;
      _images = List.of(r.images);
    }
    _loadAddresses();
    RoomRepository.mine().then((rooms) {
      if (mounted) setState(() => _myRooms = rooms);
    });
  }

  String? get _duplicateTitleError {
    final address = _selectedAddress;
    final title = _titleController.text.trim();
    if (address == null || title.isEmpty) return null;
    final duplicate = _myRooms.any(
      (r) =>
          r.id != widget.room?.id &&
          r.addressId == address.id &&
          r.title.trim().toLowerCase() == title.toLowerCase(),
    );
    return duplicate ? 'This room title already exists at the selected address' : null;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _areaController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  /// Yeu cau 1+2 (H28) - dia chi khong con nhap tay o day nua, chi chon tu
  /// danh sach da luu (H28B them moi neu chua co). Goi lai duoc nhieu lan
  /// (vd sau khi tu H28B quay ve) ma khong mat lua chon hien tai - uu tien
  /// giu dung id dang chon, chi lay theo widget.room o lan tai dau tien.
  Future<void> _loadAddresses() async {
    final addresses = await AddressRepository.mine();
    if (!mounted) return;
    final preserveId = _selectedAddress?.id ?? widget.room?.addressId;
    Address? selected;
    if (preserveId != null) {
      for (final a in addresses) {
        if (a.id == preserveId) {
          selected = a;
          break;
        }
      }
    }
    setState(() {
      _addresses = addresses;
      _selectedAddress = selected;
      _loadingAddresses = false;
    });
  }

  Future<void> _openAddAddress() async {
    final created = await Navigator.of(context).push<Address>(
      MaterialPageRoute(builder: (_) => const AddressFormScreen()),
    );
    if (!mounted) return;
    if (created != null) _selectedAddress = created;
    // Luon tai lai danh sach du created null - nguoi dung co the da sua/xoa
    // dia chi khac trong luc o man hinh H28B (khong chi tao moi) truoc khi
    // bam Back quay ve day. _loadAddresses tu giu dung _selectedAddress hien
    // tai (vua gan created o tren, hoac lua chon cu neu khong tao moi).
    await _loadAddresses();
  }

  Future<void> _pickImages() async {
    if (_readOnly) return;
    final files = await ImagePicker().pickMultiImage();
    for (final f in files) {
      final url = await uploadFile(f.path, 'room');
      _images.add(url);
    }
    setState(() {});
  }

  /// Yeu cau 6 (2026-07-12) - bat buoc dien du thong tin + it nhat 1 anh
  /// truoc khi cho phep bam Lưu (backend cung chan lai o RoomService, day
  /// chi la lop UX).
  bool get _canSave =>
      !_readOnly &&
      _titleController.text.trim().isNotEmpty &&
      _descController.text.trim().isNotEmpty &&
      _areaController.text.trim().isNotEmpty &&
      _priceController.text.trim().isNotEmpty &&
      _selectedAddress != null &&
      _images.isNotEmpty &&
      _duplicateTitleError == null;

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() => _saving = true);
    final body = {
      'title': _titleController.text.trim(),
      'description': _descController.text.trim(),
      'area': double.tryParse(_areaController.text.trim()),
      'addressId': _selectedAddress!.id,
      'price': num.tryParse(_priceController.text.trim()),
      'hasWifi': _wifi,
      'hasKitchen': _kitchen,
      'hasBalcony': _balcony,
      'imageUrls': _images,
    };
    try {
      final isFirstRoom = widget.room == null;
      if (widget.resubmit) {
        // yeu cau 2/3 - sua lai phong dang cho duyet, khong phai them/sua binh thuong.
        await RoomRepository.resubmit(widget.room!.id, body);
      } else if (isFirstRoom) {
        await RoomRepository.create(body);
      } else {
        await RoomRepository.update(widget.room!.id, body);
      }
      // Loi 2 - phong dau tien cua chu nha thi tu dong mo H40 de nhap thong
      // tin ky thuat (co so xuat hoa don sau nay) truoc khi quay lai H28.
      if (isFirstRoom && !widget.resubmit && mounted) {
        final rooms = await RoomRepository.mine();
        if (rooms.length == 1 && mounted) {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const OwnerSettingsScreen()),
          );
        }
      }
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildAddressField() {
    if (_loadingAddresses) {
      return const LinearProgressIndicator();
    }
    if (_addresses.isEmpty) {
      // H28B - chua co dia chi nao thi bam vao la mo thang man hinh them dia chi.
      return InkWell(
        onTap: _openAddAddress,
        child: const InputDecorator(
          decoration: InputDecoration(
            labelText: 'Address',
            border: OutlineInputBorder(),
            suffixIcon: Icon(Icons.add_location_alt),
          ),
          child: Text(
            'No address yet, tap to add one',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }
    return DropdownButtonFormField<int>(
      initialValue: _selectedAddress?.id,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Address',
        border: OutlineInputBorder(),
      ),
      items: [
        ..._addresses.map(
          (a) => DropdownMenuItem(
            value: a.id,
            child: Text(
              '${a.label} - ${a.address}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        const DropdownMenuItem(
          value: _addNewAddressOptionValue,
          child: Text('+ Add new address'),
        ),
      ],
      onChanged: (value) {
        if (value == _addNewAddressOptionValue) {
          _openAddAddress();
          return;
        }
        setState(() {
          _selectedAddress = _addresses.firstWhere((a) => a.id == value);
        });
      },
    );
  }

  String get _title {
    if (widget.resubmit) return 'Edit room pending approval';
    return widget.room == null ? 'Add room' : 'Edit room';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: AbsorbPointer(
        absorbing: _readOnly,
        child: Opacity(
          opacity: _readOnly ? 0.5 : 1,
          child: _buildForm(),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_readOnly)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'This room is pending approval: open "View notice" on the room card first to see what needs fixing, then come back here to edit.',
                style: TextStyle(color: AppColors.danger),
              ),
            ),
          // Yeu cau 9 - dia chi dua len dau tien, tren o ten phong, de biet
          // ngay pham vi kiem tra trung ten khi go ten phong ben duoi.
          _buildAddressField(),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Room title',
              border: const OutlineInputBorder(),
              errorText: _duplicateTitleError,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descController,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Description',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _areaController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: nonNegativeDecimalFormatters,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Area (m²)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _priceController,
            keyboardType: TextInputType.number,
            inputFormatters: nonNegativeIntegerFormatters,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Price (VND)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              AmenityToggle(
                label: 'WiFi',
                icon: Icons.wifi,
                selected: _wifi,
                onTap: () => setState(() => _wifi = !_wifi),
              ),
              AmenityToggle(
                label: 'Kitchen',
                icon: Icons.kitchen,
                selected: _kitchen,
                onTap: () => setState(() => _kitchen = !_kitchen),
              ),
              AmenityToggle(
                label: 'Balcony',
                icon: Icons.balcony,
                selected: _balcony,
                onTap: () => setState(() => _balcony = !_balcony),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ..._images.map(
                (url) => Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        AppConstants.fullUrl(url),
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      child: GestureDetector(
                        onTap: () => setState(() => _images.remove(url)),
                        child: const CircleAvatar(
                          radius: 10,
                          backgroundColor: Colors.red,
                          child: Icon(
                            Icons.close,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: _pickImages,
                child: Container(
                  width: 80,
                  height: 80,
                  color: AppColors.background,
                  child: const Icon(Icons.add_a_photo, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          if (_images.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'Please upload at least 1 photo before saving.',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _saving || !_canSave ? null : _save,
            child: _saving
                ? const CircularProgressIndicator()
                : const Text('Save'),
          ),
        ],
      );
  }
}
