import 'package:flutter/material.dart';

/// H22 - bam vao ngoi sao thu n thi cac sao tu 1..n chuyen vang, con lai trang vien den.
class StarRating extends StatelessWidget {
  final double value; // co the le (trung binh), khi readOnly
  final bool readOnly;
  final void Function(int stars)? onChanged;
  final double size;

  const StarRating({
    super.key,
    required this.value,
    this.readOnly = false,
    this.onChanged,
    this.size = 28,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final starIndex = index + 1;
        final filled = value >= starIndex;
        final icon = Icon(
          filled ? Icons.star : Icons.star_border,
          color: filled ? Colors.amber : Colors.black87,
          size: size,
        );
        if (readOnly) return icon;
        return GestureDetector(
          onTap: () => onChanged?.call(starIndex),
          child: icon,
        );
      }),
    );
  }
}
