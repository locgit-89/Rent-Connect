import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../shared/widgets/amenity_toggle.dart';

class FilterResult {
  final RangeValues priceRange;
  final RangeValues distanceRange;
  final bool wifi;
  final bool kitchen;
  final bool balcony;

  const FilterResult({
    required this.priceRange,
    required this.distanceRange,
    required this.wifi,
    required this.kitchen,
    required this.balcony,
  });
}

/// H12 - loc theo gia (0-10 trieu), khoang cach (0-10km), tien ich.
class FilterSheet extends StatefulWidget {
  final FilterResult initial;

  const FilterSheet({super.key, required this.initial});

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late RangeValues _price;
  late RangeValues _distance;
  late bool _wifi;
  late bool _kitchen;
  late bool _balcony;

  /// Yeu cau 3 (2026-07-12) - nut "Đặt lại" dua bo loc ve gia tri mac dinh,
  /// khong dong sheet de nguoi dung thay ngay ket qua truoc khi tu bam "Áp dụng".
  void _reset() {
    setState(() {
      _price = RangeValues(0, AppConstants.maxFilterPriceVnd.toDouble());
      _distance = RangeValues(0, AppConstants.maxFilterRadiusKm);
      _wifi = false;
      _kitchen = false;
      _balcony = false;
    });
  }

  @override
  void initState() {
    super.initState();
    _price = widget.initial.priceRange;
    _distance = widget.initial.distanceRange;
    _wifi = widget.initial.wifi;
    _kitchen = widget.initial.kitchen;
    _balcony = widget.initial.balcony;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Price (${(_price.start / 1000000).toStringAsFixed(1)}tr - ${(_price.end / 1000000).toStringAsFixed(1)}tr)',
            ),
            RangeSlider(
              values: _price,
              min: 0,
              max: AppConstants.maxFilterPriceVnd.toDouble(),
              divisions: 20,
              onChanged: (v) => setState(() => _price = v),
            ),
            Text(
              'Distance (${_distance.start.toStringAsFixed(0)}km - ${_distance.end.toStringAsFixed(0)}km)',
            ),
            RangeSlider(
              values: _distance,
              min: 0,
              max: AppConstants.maxFilterRadiusKm,
              divisions: 10,
              onChanged: (v) => setState(() => _distance = v),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                AmenityToggle(
                  label: 'WiFi',
                  icon: Icons.wifi,
                  selected: _wifi,
                  onTap: () => setState(() => _wifi = !_wifi),
                ),
                AmenityToggle(
                  label: 'Kitchen',
                  icon: Icons.kitchen,
                  selected: _kitchen,
                  onTap: () => setState(() => _kitchen = !_kitchen),
                ),
                AmenityToggle(
                  label: 'Balcony',
                  icon: Icons.balcony,
                  selected: _balcony,
                  onTap: () => setState(() => _balcony = !_balcony),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _reset,
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(
                      FilterResult(
                        priceRange: _price,
                        distanceRange: _distance,
                        wifi: _wifi,
                        kitchen: _kitchen,
                        balcony: _balcony,
                      ),
                    ),
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
