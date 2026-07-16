import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../models/owner_verification.dart';
import '../../shared/utils/app_notice.dart';
import '../../state/auth_provider.dart';
import '../../state/owner_verification_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'contract_terms_screen.dart';

/// yeu cau 1 - man hinh xac thuc danh tinh chu nha lan dau (mock eKYC),
/// bat buoc truoc khi duoc dang phong dau tien. Xem CLAUDE.md goc muc
/// "Xay dung quy trinh xac thuc chu nha".
class OwnerVerificationScreen extends ConsumerStatefulWidget {
  const OwnerVerificationScreen({super.key});

  @override
  ConsumerState<OwnerVerificationScreen> createState() =>
      _OwnerVerificationScreenState();
}

class _OwnerVerificationScreenState
    extends ConsumerState<OwnerVerificationScreen> {
  final _fullNameController = TextEditingController();
  final _citizenIdController = TextEditingController();
  final _citizenAddressController = TextEditingController();
  final _bankAccountController = TextEditingController();

  String? _idFrontPath;
  String? _idBackPath;
  bool _termsAccepted = false;

  // Nang cap (2026-07-16) - quet truoc CCCD ngay khi vua chon anh de tu
  // dien cac o nhap ben duoi + tach rieng anh chan dung in tren CCCD.
  bool _scanning = false;
  String? _scannedPortraitUrl;

  bool _loading = true;
  bool _submitting = false;
  OwnerVerification? _existing;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final existing = await OwnerVerificationRepository.me();
    if (!mounted) return;
    setState(() {
      _existing = existing;
      _loading = false;
      if (existing != null) {
        _fullNameController.text = existing.fullName;
        _citizenIdController.text = existing.citizenId;
        _citizenAddressController.text = existing.citizenAddress;
        _bankAccountController.text = existing.bankAccountNumber;
      }
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _citizenIdController.dispose();
    _citizenAddressController.dispose();
    _bankAccountController.dispose();
    super.dispose();
  }

  Future<void> _pick(void Function(String path) onPicked) async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file != null) setState(() => onPicked(file.path));
  }

  Future<void> _pickIdFront() async {
    await _pick((p) => _idFrontPath = p);
    _scanIdCard();
  }

  Future<void> _pickIdBack() async {
    await _pick((p) => _idBackPath = p);
    _scanIdCard();
  }

  /// Nang cap (2026-07-16) - quet truoc CCCD ngay khi vua chon anh mat truoc
  /// (va lai khi chon them mat sau, de doc dia chi ro hon) de tu dien cac o
  /// nhap ben duoi + lay anh chan dung tach rieng tu CCCD. Chi la tro giup
  /// nhap lieu (khong phai buoc xac thuc chinh thuc) nen chi dien vao o dang
  /// TRONG (khong ghi de gia tri nguoi dung da tu go), va moi loi deu bo qua
  /// lang le thay vi hien thong bao loi.
  Future<void> _scanIdCard() async {
    if (_idFrontPath == null) return;
    setState(() => _scanning = true);
    try {
      final result = await OwnerVerificationRepository.scan(
        idFrontPath: _idFrontPath!,
        idBackPath: _idBackPath,
      );
      if (!mounted) return;
      setState(() {
        if (_fullNameController.text.trim().isEmpty && result.ocrName.isNotEmpty) {
          _fullNameController.text = result.ocrName;
        }
        if (_citizenIdController.text.trim().isEmpty && result.ocrCitizenId.isNotEmpty) {
          _citizenIdController.text = result.ocrCitizenId;
        }
        if (_citizenAddressController.text.trim().isEmpty && result.ocrAddress.isNotEmpty) {
          _citizenAddressController.text = result.ocrAddress;
        }
        if (result.portraitUrl != null) {
          _scannedPortraitUrl = result.portraitUrl;
        }
      });
    } catch (_) {
      // Chi la tro giup nhap lieu - loi thi bo qua, chu nha tu dien tay.
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  bool get _canSubmit =>
      _idFrontPath != null &&
      _idBackPath != null &&
      _termsAccepted &&
      _fullNameController.text.trim().isNotEmpty &&
      _citizenIdController.text.trim().isNotEmpty &&
      _citizenAddressController.text.trim().isNotEmpty &&
      _bankAccountController.text.trim().isNotEmpty;

  Future<void> _openTerms() async {
    final agreed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ContractTermsScreen()),
    );
    if (!mounted) return;
    if (agreed == true) {
      setState(() => _termsAccepted = true);
    }
    // Tu choi/thoat khac (agreed != true): ContractTermsScreen tu dieu huong
    // thang ve Home, khong con quay lai man hinh nay - khong can lam gi them.
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() => _submitting = true);
    try {
      final result = await OwnerVerificationRepository.submit(
        fullName: _fullNameController.text.trim(),
        citizenId: _citizenIdController.text.trim(),
        citizenAddress: _citizenAddressController.text.trim(),
        bankAccountNumber: _bankAccountController.text.trim(),
        termsAccepted: _termsAccepted,
        idFrontPath: _idFrontPath!,
        idBackPath: _idBackPath!,
      );
      if (!mounted) return;
      if (result.status == 'VERIFIED') {
        await ref.read(authControllerProvider.notifier).refreshMe();
        if (!mounted) return;
        Navigator.of(context).pop(true);
      } else {
        setState(() => _existing = result);
        showAppNotice(
          context,
          result.rejectReason ?? 'Verification failed, please try again',
          isError: true,
        );
      }
    } catch (e) {
      // Truoc day khong co catch: request loi (validate/mang/server) bi
      // "nuot" hoan toan, nguoi dung khong thay thong bao gi va tuong nhu
      // xac thuc khong lam duoc gi ca.
      if (!mounted) return;
      showAppNotice(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _imagePicker(String label, String? path, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 140,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.divider),
        ),
        child: path == null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add_a_photo, color: AppColors.textSecondary),
                    const SizedBox(height: 4),
                    Text(label, style: const TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
              )
            : ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  File(path),
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_existing?.status == 'VERIFIED') {
      return Scaffold(
        appBar: AppBar(title: const Text('Owner verification')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Your owner identity has been verified — you can now list rooms.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Owner verification')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Enter complete information to verify your owner identity.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          if (_existing?.status == 'REJECTED') ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.dangerSurface,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Previous verification failed: ${_existing!.rejectReason ?? ""}\n'
                'Please check your information and photos, then resubmit.',
              ),
            ),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              Expanded(
                child: _imagePicker('ID card front', _idFrontPath, _pickIdFront),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _imagePicker('ID card back', _idBackPath, _pickIdBack),
              ),
            ],
          ),
          if (_scanning) ...[
            const SizedBox(height: 8),
            const Row(
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 8),
                Text(
                  'Scanning ID card...',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ],
          if (_scannedPortraitUrl != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    AppConstants.fullUrl(_scannedPortraitUrl!),
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Photo extracted from your ID card',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.divider),
            ),
            child: Row(
              children: [
                Icon(
                  _termsAccepted ? Icons.check_circle : Icons.description_outlined,
                  color: _termsAccepted ? Colors.green : AppColors.textSecondary,
                ),
                const SizedBox(width: 12),
                const Expanded(child: Text('Contract terms')),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: _openTerms,
                  child: Text(_termsAccepted ? 'Accepted' : 'View & agree'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _fullNameController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Full name (as on ID card)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _citizenIdController,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'ID card number',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _citizenAddressController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Address on ID card',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bankAccountController,
            onChanged: (_) => setState(() {}),
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Bank account number',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _submitting || !_canSubmit ? null : _submit,
            child: _submitting
                ? const CircularProgressIndicator()
                : const Text('Submit verification'),
          ),
        ],
      ),
    );
  }
}
