import 'package:flutter/material.dart';

/// Bo sung 06/07/2026: moi o nhap read-only phai lam mo de nguoi dung nhan biet
/// ngay khong the tuong tac, khong chi dua vao chan su kien bam.
class DisabledField extends StatelessWidget {
  final String label;
  final String value;

  const DisabledField({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 0.5,
      child: TextField(
        controller: TextEditingController(text: value),
        enabled: false,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.grey.shade200,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}
