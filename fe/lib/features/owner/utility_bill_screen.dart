import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api_client.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../models/contract.dart';
import '../../shared/utils/number_input.dart';
import '../../state/billing_repository.dart';
import '../../state/upload_repository.dart';

/// H42 - yeu cau 7 (2026-07-15): bo nut "Tinh" rieng, tong tien tu dong hien
/// ra ngay khi nhap so dien/nuoc moi (goi lai backend am tham moi lan doi so,
/// khong can bam nut). Them anh hoa don kem theo. So cu duoc dien san tu
/// Contract.lastElectricityReading/lastWaterReading (yeu cau 8).
class UtilityBillScreen extends StatefulWidget {
  final Contract contract;

  const UtilityBillScreen({super.key, required this.contract});

  @override
  State<UtilityBillScreen> createState() => _UtilityBillScreenState();
}

class _UtilityBillScreenState extends State<UtilityBillScreen> {
  final _now = DateTime.now();
  late final _elecOldController = TextEditingController(
    text: numToFieldText(widget.contract.lastElectricityReading),
  );
  final _elecNewController = TextEditingController();
  late final _waterOldController = TextEditingController(
    text: numToFieldText(widget.contract.lastWaterReading),
  );
  final _waterNewController = TextEditingController();
  String? _receiptImageUrl;
  bool _uploadingReceipt = false;
  String? _receiptError;
  num? _total;
  bool _calculating = false;
  bool _sending = false;
  String? _error;

  Future<void> _recalculate() async {
    setState(() => _calculating = true);
    try {
      final bill = await BillingRepository.calculate(
        widget.contract.id,
        month: _now.month,
        year: _now.year,
        electricityOld: num.tryParse(_elecOldController.text.trim()) ?? 0,
        electricityNew: num.tryParse(_elecNewController.text.trim()) ?? 0,
        waterOld: num.tryParse(_waterOldController.text.trim()) ?? 0,
        waterNew: num.tryParse(_waterNewController.text.trim()) ?? 0,
      );
      if (mounted) setState(() => _total = bill.totalAmount);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _calculating = false);
    }
  }

  Future<void> _pickReceipt() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return;
    setState(() {
      _uploadingReceipt = true;
      _receiptError = null;
    });
    try {
      final url = await uploadFile(file.path, 'bill');
      if (mounted) setState(() => _receiptImageUrl = url);
    } on ApiException catch (e) {
      // Loi 2 - backend tu choi anh khong phai hoa don dien/nuoc (kiem duyet
      // bang Claude vision), hien ro ly do thay vi im lang bo qua.
      if (mounted) setState(() => _receiptError = e.message);
    } finally {
      if (mounted) setState(() => _uploadingReceipt = false);
    }
  }

  /// Loi 2 - nut "Xoa anh" de chu nha bo anh hien tai va chon lai anh khac.
  void _removeReceipt() {
    setState(() {
      _receiptImageUrl = null;
      _receiptError = null;
    });
  }

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      // Dam bao tong tien da duoc tinh voi du lieu moi nhat truoc khi gui.
      await BillingRepository.calculate(
        widget.contract.id,
        month: _now.month,
        year: _now.year,
        electricityOld: num.tryParse(_elecOldController.text.trim()) ?? 0,
        electricityNew: num.tryParse(_elecNewController.text.trim()) ?? 0,
        waterOld: num.tryParse(_waterOldController.text.trim()) ?? 0,
        waterNew: num.tryParse(_waterNewController.text.trim()) ?? 0,
      );
      await BillingRepository.send(
        widget.contract.id,
        month: _now.month,
        year: _now.year,
        receiptImageUrl: _receiptImageUrl,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Utility bill for ${_now.month}/${_now.year}')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Room: ${widget.contract.roomTitle} - Tenant: ${widget.contract.tenantName}',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _elecOldController,
              keyboardType: TextInputType.number,
              inputFormatters: nonNegativeIntegerFormatters,
              onChanged: (_) => _recalculate(),
              decoration: const InputDecoration(
                labelText: 'Previous electricity reading',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _elecNewController,
              keyboardType: TextInputType.number,
              inputFormatters: nonNegativeIntegerFormatters,
              onChanged: (_) => _recalculate(),
              decoration: const InputDecoration(
                labelText: 'New electricity reading',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _waterOldController,
              keyboardType: TextInputType.number,
              inputFormatters: nonNegativeIntegerFormatters,
              onChanged: (_) => _recalculate(),
              decoration: const InputDecoration(
                labelText: 'Previous water reading',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _waterNewController,
              keyboardType: TextInputType.number,
              inputFormatters: nonNegativeIntegerFormatters,
              onChanged: (_) => _recalculate(),
              decoration: const InputDecoration(
                labelText: 'New water reading',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _uploadingReceipt ? null : _pickReceipt,
                    icon: _uploadingReceipt
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.receipt_long),
                    label: Text(
                      _uploadingReceipt
                          ? 'Checking photo...'
                          : _receiptImageUrl == null
                          ? 'Add utility receipt photo'
                          : 'Receipt photo added (tap to change)',
                    ),
                  ),
                ),
                if (_receiptImageUrl != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Delete photo',
                    onPressed: _removeReceipt,
                    icon: const Icon(Icons.delete, color: AppColors.danger),
                  ),
                ],
              ],
            ),
            if (_receiptError != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _receiptError!,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            if (_receiptImageUrl != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    AppConstants.fullUrl(_receiptImageUrl!),
                    height: 120,
                  ),
                ),
              ),
            if (_total != null || _calculating)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _calculating ? 'Calculating...' : 'Total: $_total',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!, style: const TextStyle(color: AppColors.danger)),
              ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _sending ? null : _send,
              child: _sending
                  ? const CircularProgressIndicator()
                  : const Text('Send to tenant'),
            ),
          ],
        ),
      ),
    );
  }
}
