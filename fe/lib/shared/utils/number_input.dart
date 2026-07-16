import 'package:flutter/services.dart';

/// Loi 1/Loi 3 (2026-07-16) - dung chung cho MOI o nhap so nguyen khong am
/// (gia phong, tien coc, don gia dien/nuoc, chi so dien/nuoc, ngay tinh
/// tien...): chan hoan toan dau tru/dau cham NGAY O TANG WIDGET (khong chi
/// dua vao keyboardType, vi so am/thap phan van lot qua duoc tren mot so
/// ban phim/thiet bi/paste). Dung chung 1 danh sach formatters de moi man
/// hinh nhat quan, khong tu che tung noi.
final List<TextInputFormatter> nonNegativeIntegerFormatters = [
  FilteringTextInputFormatter.digitsOnly,
];

/// Cho cac o cho phep so thap phan khong am (vd dien tich phong) - van chan
/// dau tru, chi cho toi da 1 dau cham.
final List<TextInputFormatter> nonNegativeDecimalFormatters = [
  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
];

/// Loi 3 - hien 1 gia trị num de dien san vao TextField dang so nguyen sach
/// (vd 100 thay vi "100.0" - loi "ky tu thua" khi backend tra ve so thap
/// phan cho 1 gia tri thuc chat luon la so nguyen).
String numToFieldText(num? value) =>
    value == null ? '' : value.round().toString();

/// Nhu numToFieldText nhung cho cac truong cho phep thap phan (vd dien tich
/// phong) - chi bo ".0" thua khi gia tri thuc su la so nguyen, van giu phan
/// thap phan khi co (vd 20.5 van hien "20.5", 20.0 hien "20").
String numToDecimalFieldText(num? value) {
  if (value == null) return '';
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toString();
}
