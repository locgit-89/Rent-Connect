import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

/// Loi 1 (2026-07-16) - SnackBar neo o DAY man hinh nen bi bottom
/// sheet/dialog dang mo (vd popup binh luan/cham sao) che khuat hoan toan,
/// nguoi dung khong thay duoc thong bao loi/thanh cong. Ham nay thay the
/// SnackBar: chen thang vao ROOT Overlay (rootOverlay: true) nen luon noi
/// TREN MOI popup/bottom sheet/dialog dang mo, hien o giua-tren man hinh
/// thay vi duoi cung. Dung o MOI cho truoc day goi
/// ScaffoldMessenger.showSnackBar de nhat quan 1 logic hien thi thong bao
/// duy nhat trong toan app.
void showAppNotice(BuildContext context, String message, {bool isError = false}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (overlayContext) => Positioned(
      top: MediaQuery.of(overlayContext).padding.top + 16,
      left: 24,
      right: 24,
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isError ? AppColors.danger : AppColors.primaryDark,
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [
              BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 2)),
            ],
          ),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  Future.delayed(const Duration(seconds: 3), () {
    entry.remove();
  });
}
