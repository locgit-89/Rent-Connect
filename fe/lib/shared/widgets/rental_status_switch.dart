import 'package:flutter/material.dart';

/// H11B/H33/H36B/H37/H38/H41 - nut gat "Da cho thue" 3 trang thai (image/icon2.png):
/// trang = chua cho thue, do = cho khach xac nhan, xanh la = dang cho thue.
enum RentalStatus { available, pending, rented }

class RentalStatusSwitch extends StatelessWidget {
  final RentalStatus status;

  /// available -> tap se mo H33 (tao yeu cau hop dong moi).
  final VoidCallback? onToggleOn;

  /// pending -> huy yeu cau dang cho; rented -> mo xac nhan H41 roi tat cho thue.
  final VoidCallback? onToggleOff;

  const RentalStatusSwitch({
    super.key,
    required this.status,
    this.onToggleOn,
    this.onToggleOff,
  });

  Color get _trackColor => switch (status) {
    RentalStatus.available => Colors.white,
    RentalStatus.pending => Colors.red,
    RentalStatus.rented => Colors.green,
  };

  Alignment get _thumbAlign =>
      status == RentalStatus.available ? Alignment.centerRight : Alignment.centerLeft;

  String get _label => switch (status) {
    RentalStatus.available => 'Not rented',
    RentalStatus.pending => 'Awaiting tenant confirmation',
    RentalStatus.rented => 'Rented',
  };

  void _handleTap() {
    if (status == RentalStatus.available) {
      onToggleOn?.call();
    } else {
      onToggleOff?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 30,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: _trackColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black54),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 150),
              alignment: _thumbAlign,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.blueGrey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.black54),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(_label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
