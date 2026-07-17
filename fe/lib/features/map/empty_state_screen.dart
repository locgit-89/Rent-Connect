import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

/// H1A/H1B/H1C/H1D - hien khi user chua dang ky/dang nhap bam vao Yeu thich/Da o/Tin nhan/Cuoc goi.
class EmptyStateScreen extends StatelessWidget {
  final String title;
  final String message;

  const EmptyStateScreen({
    super.key,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      backgroundColor: AppColors.primarySurface,
      body: Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
