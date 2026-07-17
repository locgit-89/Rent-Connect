import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/api_client.dart';
import '../../core/app_theme.dart';
import '../../models/contract.dart';
import '../../models/room.dart';
import '../../shared/utils/number_input.dart';
import '../../shared/widgets/disabled_field.dart';
import '../../state/billing_repository.dart';
import '../../state/contract_repository.dart';

/// H33 - chu nha dien thong tin khach thue khi bat "Da cho thue".
///
/// 3 che do dung chung 1 man hinh:
/// - Tao moi (renewalContract va editTemp deu null): nhu truoc.
/// - Gia han (yeu cau 6): renewalContract != null - nguoi thue giu nguyen
///   (hien thi read-only), cac gia tri khac duoc dien san tu hop dong cu,
///   chu nha co the sua truoc khi Luu. Luu se goi ContractRepository.renew.
/// - Sua lai hop dong dang "Cho xac nhan" (yeu cau 11): editTemp != null -
///   moi field deu dien san va van sua duoc (ke ca ten/SDT khach thue). Luu
///   se goi ContractRepository.saveEdit. Neu roi man hinh ma khong Luu thi
///   phai goi cancelEdit de tra hop dong tam ve trang thai binh thuong (het
///   "Dang cap nhat"), xem PopScope trong build().
class RentFormScreen extends StatefulWidget {
  final Room room;
  final Contract? renewalContract;
  final ContractTemp? editTemp;

  const RentFormScreen({
    super.key,
    required this.room,
    this.renewalContract,
    this.editTemp,
  });

  @override
  State<RentFormScreen> createState() => _RentFormScreenState();
}

class _RentFormScreenState extends State<RentFormScreen> {
  bool get _isRenewal => widget.renewalContract != null;
  bool get _isEditingPending => widget.editTemp != null;

  late final _nameController = TextEditingController(
    text: widget.editTemp?.tenantName ?? widget.renewalContract?.tenantName ?? '',
  );
  late final _phoneController = TextEditingController(
    text: widget.editTemp?.tenantPhone ?? widget.renewalContract?.tenantPhone ?? '',
  );
  late final _priceController = TextEditingController(
    text: numToFieldText(
      widget.editTemp?.price ?? widget.renewalContract?.price ?? widget.room.price,
    ),
  );
  late final _depositController = TextEditingController(
    text: numToFieldText(widget.editTemp?.deposit ?? widget.renewalContract?.deposit),
  );
  late final _noteController = TextEditingController(
    text: widget.editTemp?.note ?? widget.renewalContract?.note ?? '',
  );
  // Yeu cau 7 (2026-07-12) - tien dien/nuoc rieng cho hop dong nay.
  late final _electricityPriceController = TextEditingController(
    text: numToFieldText(
      widget.editTemp?.electricityPrice ?? widget.renewalContract?.electricityPrice,
    ),
  );
  late final _waterPriceController = TextEditingController(
    text: numToFieldText(
      widget.editTemp?.waterPrice ?? widget.renewalContract?.waterPrice,
    ),
  );
  // yeu cau 8 (2026-07-15) - so dien/nuoc hien tai luc bat dau/gia han thue,
  // dung lam "so cu" khi gui thong bao tien nha lan dau (yeu cau 7).
  late final _electricityReadingController = TextEditingController(
    text: numToFieldText(
      widget.editTemp?.lastElectricityReading ??
          widget.renewalContract?.lastElectricityReading,
    ),
  );
  late final _waterReadingController = TextEditingController(
    text: numToFieldText(
      widget.editTemp?.lastWaterReading ?? widget.renewalContract?.lastWaterReading,
    ),
  );
  late DateTime _moveInDate =
      widget.editTemp?.moveInDate ?? widget.renewalContract?.endDate ?? DateTime.now();
  // Yeu cau 5 - bo lua chon "Vo thoi han", luon co gia tri mac dinh.
  late int? _durationMonths =
      widget.editTemp?.durationMonths ?? widget.renewalContract?.durationMonths ?? 1;
  String? _error;
  bool _saving = false;
  bool _savedEdit = false;

  @override
  void initState() {
    super.initState();
    // Yeu cau 12 - dien san gia dien/nuoc mac dinh cua chu nha (H40) de de
    // quan sat, chu nha van sua truc tiep duoc. Khong ghi de khi dang gia
    // han/sua lai hop dong (da co gia tri cu dien san o tren).
    if (!_isRenewal && !_isEditingPending) {
      BillingRepository.mySettings().then((settings) {
        if (!mounted) return;
        setState(() {
          _electricityPriceController.text = numToFieldText(
            settings.electricityPrice,
          );
          _waterPriceController.text = numToFieldText(settings.waterPrice);
        });
      }).catchError((_) {});
    }
  }

  Future<void> _pickMoveInDate() async {
    final today = DateTime.now();
    final firstDate = DateTime(today.year, today.month, today.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _moveInDate.isBefore(firstDate) ? firstDate : _moveInDate,
      // Yeu cau 4 - khong cho chon ngay vao o truoc hom nay, cac ngay qua khu
      // se tu dong bi lam mo va khong chon duoc (showDatePicker tu xu ly dua
      // vao firstDate).
      firstDate: firstDate,
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _moveInDate = picked);
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (_isRenewal) {
        await ContractRepository.renew(
          widget.renewalContract!.id,
          price: num.tryParse(_priceController.text.trim()) ??
              widget.renewalContract!.price,
          deposit: num.tryParse(_depositController.text.trim()),
          note: _noteController.text.trim().isEmpty
              ? null
              : _noteController.text.trim(),
          electricityPrice: num.tryParse(_electricityPriceController.text.trim()),
          waterPrice: num.tryParse(_waterPriceController.text.trim()),
          electricityReading: num.tryParse(_electricityReadingController.text.trim()),
          waterReading: num.tryParse(_waterReadingController.text.trim()),
          moveInDate: _moveInDate,
          durationMonths: _durationMonths ?? 1,
        );
      } else if (_isEditingPending) {
        await ContractRepository.saveEdit(
          widget.editTemp!.id,
          tenantName: _nameController.text.trim(),
          tenantPhone: _phoneController.text.trim(),
          price: num.tryParse(_priceController.text.trim()) ??
              widget.editTemp!.price,
          deposit: num.tryParse(_depositController.text.trim()),
          note: _noteController.text.trim().isEmpty
              ? null
              : _noteController.text.trim(),
          electricityPrice: num.tryParse(_electricityPriceController.text.trim()),
          waterPrice: num.tryParse(_waterPriceController.text.trim()),
          moveInDate: _moveInDate,
          durationMonths: _durationMonths,
        );
        _savedEdit = true;
      } else {
        await ContractRepository.createRent(
          widget.room.id,
          tenantName: _nameController.text.trim(),
          tenantPhone: _phoneController.text.trim(),
          price: num.tryParse(_priceController.text.trim()) ?? widget.room.price,
          deposit: num.tryParse(_depositController.text.trim()),
          note: _noteController.text.trim().isEmpty
              ? null
              : _noteController.text.trim(),
          electricityPrice: num.tryParse(_electricityPriceController.text.trim()),
          waterPrice: num.tryParse(_waterPriceController.text.trim()),
          electricityReading: num.tryParse(_electricityReadingController.text.trim()),
          waterReading: num.tryParse(_waterReadingController.text.trim()),
          moveInDate: _moveInDate,
          durationMonths: _durationMonths,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String get _title {
    if (_isRenewal) return 'Renew contract';
    if (_isEditingPending) return 'Edit contract';
    return 'Tenant information';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        // Yeu cau 11 - neu thoat man hinh sua ma chua bam Luu, tra hop dong
        // tam ve trang thai binh thuong (het "Dang cap nhat") de khach thue
        // xac nhan lai duoc.
        if (_isEditingPending && !_savedEdit) {
          ContractRepository.cancelEdit(widget.editTemp!.id);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_title)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Room: ${widget.room.title}'),
            const SizedBox(height: 12),
            if (_isRenewal) ...[
              DisabledField(label: 'Tenant name', value: _nameController.text),
              const SizedBox(height: 12),
              DisabledField(
                label: 'Tenant phone number',
                value: _phoneController.text,
              ),
            ] else ...[
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Tenant name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Tenant phone number (must already have an account)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              inputFormatters: nonNegativeIntegerFormatters,
              decoration: const InputDecoration(
                labelText: 'Rent price',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _depositController,
              keyboardType: TextInputType.number,
              inputFormatters: nonNegativeIntegerFormatters,
              decoration: const InputDecoration(
                labelText: 'Deposit (paid upfront, refunded on move-out)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _electricityPriceController,
              keyboardType: TextInputType.number,
              inputFormatters: nonNegativeIntegerFormatters,
              decoration: const InputDecoration(
                labelText: 'Electricity price',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _waterPriceController,
              keyboardType: TextInputType.number,
              inputFormatters: nonNegativeIntegerFormatters,
              decoration: const InputDecoration(
                labelText: 'Water price',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _electricityReadingController,
              keyboardType: TextInputType.number,
              inputFormatters: nonNegativeIntegerFormatters,
              decoration: const InputDecoration(
                labelText: 'Current electricity reading',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _waterReadingController,
              keyboardType: TextInputType.number,
              inputFormatters: nonNegativeIntegerFormatters,
              decoration: const InputDecoration(
                labelText: 'Current water reading',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _pickMoveInDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Move-in date',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
                child: Text(DateFormat('dd/MM/yyyy').format(_moveInDate)),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              initialValue: _durationMonths,
              decoration: const InputDecoration(
                labelText: 'Lease duration (months)',
                border: OutlineInputBorder(),
              ),
              items: [
                ...List.generate(24, (i) => i + 1).map(
                  (m) => DropdownMenuItem<int?>(
                    value: m,
                    child: Text('$m month${m > 1 ? 's' : ''}'),
                  ),
                ),
              ],
              onChanged: (value) => setState(() => _durationMonths = value),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Note (description, owner requirements...)',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!, style: const TextStyle(color: AppColors.danger)),
              ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const CircularProgressIndicator()
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
