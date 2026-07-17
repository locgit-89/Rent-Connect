import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/app_theme.dart';
import '../../models/address.dart';
import '../../shared/utils/app_notice.dart';
import '../../state/address_repository.dart';
import '../../state/geocode_repository.dart';

/// H28B - chu nha them 1 dia chi moi (mo khi chua co dia chi nao trong danh
/// sach, hoac chu dong bam "+ Thêm địa chỉ mới" tu dropdown o H28), hoac sua
/// 1 dia chi da luu (khi [existing] khac null - bam nut "Sửa" trong danh
/// sach dia chi cu ben duoi form). Danh sach ben duoi cung cho phep xoa
/// truc tiep tung dia chi.
class AddressFormScreen extends StatefulWidget {
  final Address? existing;

  const AddressFormScreen({super.key, this.existing});

  @override
  State<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends State<AddressFormScreen> {
  late final _labelController = TextEditingController(
    text: widget.existing?.label ?? '',
  );
  late final _addressController = TextEditingController(
    text: widget.existing?.address ?? '',
  );
  List<AddressSuggestion> _suggestions = [];
  Timer? _debounce;
  bool _saving = false;

  List<Address> _addresses = [];
  bool _loadingAddresses = true;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _loadAddresses();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _labelController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadAddresses() async {
    final addresses = await AddressRepository.mine();
    if (mounted) {
      setState(() {
        _addresses = addresses;
        _loadingAddresses = false;
      });
    }
  }

  void _onAddressChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 4) {
      setState(() => _suggestions = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      final results = await GeocodeRepository.suggest(value);
      if (mounted) setState(() => _suggestions = results);
    });
  }

  void _selectSuggestion(AddressSuggestion s) {
    setState(() {
      _addressController.text = s.displayName;
      _suggestions = [];
    });
    FocusScope.of(context).unfocus();
  }

  bool get _canSave =>
      _labelController.text.trim().isNotEmpty &&
      _addressController.text.trim().isNotEmpty;

  /// Backend tu geocode lai chuoi dia chi va se tra loi (422) voi thong bao
  /// "Địa chỉ này không thể khớp sang bản đồ được" neu khong xac dinh duoc
  /// toa do - dam bao moi dia chi luu vao he thong deu khop chinh xac len
  /// ban do.
  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final label = _labelController.text.trim();
      final address = _addressController.text.trim();
      final saved = _isEditing
          ? await AddressRepository.update(
              widget.existing!.id,
              label: label,
              address: address,
            )
          : await AddressRepository.create(label: label, address: address);
      if (mounted) Navigator.of(context).pop(saved);
    } on ApiException catch (e) {
      if (mounted) {
        showAppNotice(context, e.message, isError: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _editAddress(Address address) async {
    final updated = await Navigator.of(context).push<Address>(
      MaterialPageRoute(
        builder: (_) => AddressFormScreen(existing: address),
      ),
    );
    if (updated != null) _loadAddresses();
  }

  Future<void> _deleteAddress(Address address) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete address'),
        content: Text('Delete address "${address.label}"?'),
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
    if (confirmed != true) return;
    try {
      await AddressRepository.delete(address.id);
      _loadAddresses();
    } on ApiException catch (e) {
      if (mounted) {
        showAppNotice(context, e.message, isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit address' : 'Add address'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _labelController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Label (e.g. Le Loi Boarding House)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _addressController,
            onChanged: (value) {
              setState(() {});
              _onAddressChanged(value);
            },
            decoration: const InputDecoration(
              labelText: 'Address',
              border: OutlineInputBorder(),
            ),
          ),
          if (_suggestions.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.divider),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _suggestions
                    .map(
                      (s) => ListTile(
                        dense: true,
                        leading: const Icon(Icons.location_on_outlined),
                        title: Text(s.displayName, maxLines: 2),
                        onTap: () => _selectSuggestion(s),
                      ),
                    )
                    .toList(),
              ),
            ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _saving || !_canSave ? null : _save,
            child: _saving
                ? const CircularProgressIndicator()
                : const Text('Done'),
          ),
          const SizedBox(height: 32),
          const Divider(),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Saved addresses',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          if (_loadingAddresses)
            const Center(child: CircularProgressIndicator())
          else if (_addresses.isEmpty)
            const Text(
              'No addresses yet.',
              style: TextStyle(color: AppColors.textSecondary),
            )
          else
            ..._addresses.map(
              (a) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(a.label),
                  subtitle: Text(a.address),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        tooltip: 'Edit',
                        onPressed: () => _editAddress(a),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: AppColors.danger),
                        tooltip: 'Delete',
                        onPressed: () => _deleteAddress(a),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
