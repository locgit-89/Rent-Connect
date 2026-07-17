import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

/// Sua 2026-07-16 (yeu cau xac thuc chu nha) - thay the buoc "anh chan
/// dung + so khop khuon mat" (khong dang tin cay tren anh chup dien thoai
/// thuong, xem OwnerVerificationService) bang buoc doc + dong y dieu khoan
/// hop dong, giong cac app cho thue/thuong mai dien tu khac. Chi co tac dung
/// khi mo tu OwnerVerificationScreen:
/// - Bam "Dong y": tra ve `true` cho man hinh nhap thong tin (Navigator.pop),
///   tiep tuc luong xac thuc binh thuong.
/// - Bam "Tu choi" HOAC thoat ra bang bat cu cach nao khac (nut back he
///   thong, vuot back gesture): coi nhu khong dong y -> quay thang ve man
///   hinh Home, khong quay lai man hinh nhap thong tin xac thuc.
class ContractTermsScreen extends StatelessWidget {
  const ContractTermsScreen({super.key});

  void _goHome(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _goHome(context);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Contract terms')),
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'RentFull Owner Agreement',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Please read carefully before submitting your owner verification.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    SizedBox(height: 16),
                    _Clause(
                      title: 'Article 1. Accurate information',
                      body:
                          'You confirm that your full name, ID card number and address entered in '
                          'the verification form are true, accurate and match your own valid ID '
                          'card. Providing someone else\'s information or a fraudulent ID is strictly '
                          'prohibited and may result in permanent account suspension.',
                    ),
                    _Clause(
                      title: 'Article 2. Listing responsibility',
                      body:
                          'Every room you list must genuinely exist, be available for rent, and be '
                          'described and photographed accurately (real photos of the actual room, no '
                          'stock photos or photos of a different property).',
                    ),
                    _Clause(
                      title: 'Article 3. Tenant obligations',
                      body:
                          'You agree to honor the contract terms shown to tenants (price, deposit, '
                          'utility charges) and to communicate any change through the app\'s '
                          'notification system rather than outside the platform.',
                    ),
                    _Clause(
                      title: 'Article 4. Violation handling',
                      body:
                          'Rooms or accounts found to violate these terms (fake listings, repeated '
                          'verified reports, impersonation) may be hidden, disabled or permanently '
                          'removed by the administrator without prior notice.',
                    ),
                    _Clause(
                      title: 'Article 5. Data & privacy',
                      body:
                          'Your ID photos and submitted information are used solely to verify your '
                          'owner identity and are not shared with any third party outside this '
                          'platform.',
                    ),
                    _Clause(
                      title: 'Article 6. Effect',
                      body:
                          'By tapping "I agree" below, you accept all articles above. If you tap '
                          '"Decline" (or leave this screen any other way), your verification will '
                          'not be submitted and you will be returned to the home screen.',
                    ),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _goHome(context),
                        child: const Text('Decline'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        child: const Text('I agree'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Clause extends StatelessWidget {
  final String title;
  final String body;

  const _Clause({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(body),
        ],
      ),
    );
  }
}
