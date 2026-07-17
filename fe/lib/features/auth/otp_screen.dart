import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_theme.dart';
import '../../state/auth_provider.dart';
import 'login_screen.dart';

/// H5 (nhap OTP) / H6 (nhap sai). Backend tra thang otpCode ve de hien thi (mock, khong gui SMS that).
class OtpScreen extends ConsumerStatefulWidget {
  final String pendingToken;
  final String otpCode;
  final String phone;

  const OtpScreen({
    super.key,
    required this.pendingToken,
    required this.otpCode,
    required this.phone,
  });

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  late String _pendingToken;
  late String _otpCode;
  final _codeController = TextEditingController();
  String? _message;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _pendingToken = widget.pendingToken;
    _otpCode = widget.otpCode;
  }

  Future<void> _confirm() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      setState(() => _message = 'Please enter the OTP code');
      return;
    }
    setState(() {
      _message = null;
      _loading = true;
    });
    final result = await ref
        .read(authControllerProvider.notifier)
        .verifyOtp(_pendingToken, code);
    if (!mounted) return;
    setState(() => _loading = false);

    if (result.matched) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }
    if (result.maxAttemptsReached) {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }
    setState(() => _message = 'Incorrect code, attempt ${result.attempts}');
  }

  Future<void> _resend() async {
    final challenge = await ref
        .read(authControllerProvider.notifier)
        .resendOtp(_pendingToken);
    setState(() {
      _pendingToken = challenge.pendingToken;
      _otpCode = challenge.otpCode;
      _message = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Enter OTP code'),
        leading: BackButton(
          onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Phone number: ${widget.phone}'),
            const SizedBox(height: 8),
            Text(
              'OTP code (mock): $_otpCode',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _codeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Enter OTP code',
                border: OutlineInputBorder(),
              ),
            ),
            if (_message != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _message!,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loading ? null : _confirm,
              child: _loading
                  ? const CircularProgressIndicator()
                  : const Text('Confirm'),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: _resend, child: const Text('Resend OTP code')),
          ],
        ),
      ),
    );
  }
}
