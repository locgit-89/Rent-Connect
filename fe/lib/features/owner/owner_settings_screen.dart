import 'package:flutter/material.dart';

import '../../shared/utils/number_input.dart';
import '../../state/billing_repository.dart';

/// H40 - gia dien/nuoc, ngay tinh tien.
class OwnerSettingsScreen extends StatefulWidget {
  const OwnerSettingsScreen({super.key});

  @override
  State<OwnerSettingsScreen> createState() => _OwnerSettingsScreenState();
}

class _OwnerSettingsScreenState extends State<OwnerSettingsScreen> {
  final _elecController = TextEditingController();
  final _waterController = TextEditingController();
  final _dayController = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final settings = await BillingRepository.mySettings();
    _elecController.text = numToFieldText(settings.electricityPrice);
    _waterController.text = numToFieldText(settings.waterPrice);
    _dayController.text = numToFieldText(settings.billingDay);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    await BillingRepository.updateSettings(
      num.tryParse(_elecController.text.trim()) ?? 0,
      num.tryParse(_waterController.text.trim()) ?? 0,
      int.tryParse(_dayController.text.trim()) ?? 1,
    );
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Billing settings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _elecController,
                    keyboardType: TextInputType.number,
                    inputFormatters: nonNegativeIntegerFormatters,
                    decoration: const InputDecoration(
                      labelText: 'Electricity price (VND/unit)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _waterController,
                    keyboardType: TextInputType.number,
                    inputFormatters: nonNegativeIntegerFormatters,
                    decoration: const InputDecoration(
                      labelText: 'Water price (VND/unit)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _dayController,
                    keyboardType: TextInputType.number,
                    inputFormatters: nonNegativeIntegerFormatters,
                    decoration: const InputDecoration(
                      labelText: 'Monthly billing day (1-28)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(onPressed: _save, child: const Text('Save')),
                ],
              ),
            ),
    );
  }
}
