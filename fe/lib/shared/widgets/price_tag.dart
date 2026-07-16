import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

/// Vd 3.500.000 -> "3tr5" (H2). Dung chung 1 cho toan app, khong tu format o tung noi.
String formatPriceShort(num price) {
  final value = price.toInt();
  final millions = value ~/ 1000000;
  final remainder = value % 1000000;
  final hundredThousand = remainder ~/ 100000;
  if (millions == 0) {
    final thousands = value ~/ 1000;
    return '${thousands}k';
  }
  return hundredThousand > 0
      ? '$millions'
            'tr$hundredThousand'
      : '$millions'
            'tr';
}

class PriceTag extends StatelessWidget {
  final num price;
  final String? precomputedLabel;
  final TextStyle? style;

  const PriceTag({
    super.key,
    required this.price,
    this.precomputedLabel,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final label = precomputedLabel ?? formatPriceShort(price);
    return Text(
      label,
      style:
          style ??
          const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark),
    );
  }
}
