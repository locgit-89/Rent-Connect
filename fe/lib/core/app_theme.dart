import 'package:flutter/material.dart';

/// He mau xanh lam chu dao cho toan bo ung dung (Hoan thien giao dien).
/// AppColors.success/danger CHI danh rieng cho 2 trang thai phong da chot tu
/// truoc: "Dang thue" = xanh (success), "Da ket thuc" = do (danger) - xem
/// history_screen.dart va contract_detail_screen.dart. Khong dung 2 mau nay
/// cho muc dich khac de tranh nham lan voi trang thai phong.
class AppColors {
  AppColors._();

  static const primary = Color(0xFF1565C0);
  static const primaryDark = Color(0xFF0D47A1);
  static const primaryLight = Color(0xFF4C8DDA);
  static const primarySurface = Color(0xFFE3EEFC);
  static const primaryContainer = Color(0xFFD2E4FA);

  static const background = Color(0xFFF2F7FD);
  static const surface = Colors.white;

  static const success = Color(0xFF2E7D32);
  static const successSurface = Color(0xFFE5F3E7);
  static const danger = Color(0xFFD32F2F);
  static const dangerSurface = Color(0xFFFBEAEA);
  static const amber = Color(0xFFFFA000);
  static const amberDark = Color(0xFFB77400);
  static const amberSurface = Color(0xFFFFF3DE);

  static const textPrimary = Color(0xFF15223A);
  static const textSecondary = Color(0xFF5C7089);
  static const divider = Color(0xFFDDE7F1);

  /// Bubble tin nhan cua minh: nen xanh dam + chu trang - luon chi dinh RO ca
  /// 2 mau cung nhau, khong dua vao mau chu mac dinh cua theme (Loi da phat
  /// hien: truoc day bubble mau nhat + chu mac dinh -> khi doi theme he thong
  /// mau chu co the doi theo va trung mau nen).
  static const bubbleMineBg = primary;
  static const bubbleMineText = Colors.white;
  static const bubbleOtherBg = Color(0xFFE8EEF5);
  static const bubbleOtherText = textPrimary;
}

class AppTheme {
  AppTheme._();

  static ThemeData light = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.primaryDark,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      error: AppColors.danger,
    ),
    textTheme: ThemeData.light().textTheme.apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    ),
    appBarTheme: const AppBarTheme(
      centerTitle: true,
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 1.5,
      margin: const EdgeInsets.all(8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.4),
        disabledForegroundColor: Colors.white70,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.primary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.primary),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      labelStyle: const TextStyle(color: AppColors.textSecondary),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.surface,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.textSecondary,
      type: BottomNavigationBarType.fixed,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.primarySurface,
      labelStyle: const TextStyle(color: AppColors.primary),
      selectedColor: AppColors.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      side: BorderSide.none,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.divider),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.textPrimary,
      contentTextStyle: const TextStyle(color: Colors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
  );
}
