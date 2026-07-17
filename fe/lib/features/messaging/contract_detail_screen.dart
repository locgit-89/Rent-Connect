import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/app_theme.dart';
import '../../models/contract.dart';
import '../../models/notification.dart';
import '../../state/contract_repository.dart';
import '../../shared/utils/app_notice.dart';
import '../../shared/widgets/price_tag.dart';

/// H27B - chi tiet hop dong. 2 che do dung chung 1 man hinh:
/// - Mac dinh (`notification`): mo tu 1 the thong bao o H27A (khach thue), co
///   the Xac nhan/Huy neu dang cho xu ly.
/// - `.readOnly` (`contract`) - Nang cap 2 (2026-07-13): chu nha xem truc
///   tiep tu H37 (danh sach phong dang cho thue), chi doc, khong goi API,
///   khong co nut Xac nhan/Huy - thay the hoan toan cho ContractViewScreen
///   tam thoi truoc do.
class ContractDetailScreen extends StatefulWidget {
  final AppNotification? notification;
  final Contract? contract;

  const ContractDetailScreen({super.key, required AppNotification this.notification})
      : contract = null;

  const ContractDetailScreen.readOnly({super.key, required Contract this.contract})
      : notification = null;

  @override
  State<ContractDetailScreen> createState() => _ContractDetailScreenState();
}

class _ContractDetailScreenState extends State<ContractDetailScreen> {
  bool _loading = true;
  bool _acting = false;
  String? _error;
  ContractTemp? _temp;
  Contract? _contract;

  bool get _isPendingTemp =>
      widget.notification != null &&
      widget.notification!.pending &&
      widget.notification!.relatedTempId != null;

  @override
  void initState() {
    super.initState();
    if (widget.contract != null) {
      _contract = widget.contract;
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_isPendingTemp) {
        _temp = await ContractRepository.getTemp(
          widget.notification!.relatedTempId!,
        );
      } else if (widget.notification?.contractId != null) {
        _contract = await ContractRepository.getContract(
          widget.notification!.contractId!,
        );
      }
    } catch (_) {
      _error = 'Could not load contract details. Please try again.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirm() async {
    final temp = _temp;
    if (temp == null) return;
    setState(() => _acting = true);
    try {
      await ContractRepository.confirmTemp(temp.id);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() => _acting = false);
        showAppNotice(context, 'Confirmation failed, please try again.', isError: true);
      }
    }
  }

  Future<void> _cancel() async {
    final temp = _temp;
    if (temp == null) return;
    setState(() => _acting = true);
    try {
      await ContractRepository.cancelTemp(temp.id);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() => _acting = false);
        showAppNotice(context, 'Cancellation failed, please try again.', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contract details')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(onPressed: _load, child: const Text('Retry')),
                  ],
                ),
              ),
            )
          : (_temp == null && _contract == null)
          ? const Center(child: Text('This contract data no longer exists.'))
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ..._buildDetailRows(),
                  const Spacer(),
                  if (_isPendingTemp && _temp != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Yeu cau 11 - chan xac nhan trong luc chu nha dang
                        // "Sua lai hop dong" (updating=true).
                        if (_temp!.updating)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: Text(
                              'The owner is updating the contract, please wait.',
                              style: TextStyle(
                                color: AppColors.amberDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _acting ? null : _cancel,
                                child: const Text('Cancel'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: (_acting || _temp!.updating)
                                    ? null
                                    : _confirm,
                                child: _acting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('Confirm'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Close'),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  List<Widget> _buildDetailRows() {
    final temp = _temp;
    final contract = _contract;
    if (temp != null) {
      return [
        Text(
          temp.actionType == 'CREATE' ? 'New rental contract' : 'Contract amendment request',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 12),
        Text('Room: ${temp.roomTitle}'),
        const SizedBox(height: 4),
        Text('Address: ${temp.roomAddress}'),
        const SizedBox(height: 4),
        Text('Tenant: ${temp.tenantName} - ${temp.tenantPhone}'),
        const SizedBox(height: 8),
        Row(children: [const Text('Price: '), PriceTag(price: temp.price)]),
        if (temp.deposit != null) ...[
          const SizedBox(height: 4),
          Row(children: [const Text('Deposit: '), PriceTag(price: temp.deposit!)]),
        ],
        if (temp.electricityPrice != null) ...[
          const SizedBox(height: 4),
          Text('Electricity price: ${temp.electricityPrice}đ'),
        ],
        if (temp.waterPrice != null) ...[
          const SizedBox(height: 4),
          Text('Water price: ${temp.waterPrice}đ'),
        ],
        const SizedBox(height: 8),
        Text('Move-in date: ${DateFormat('dd/MM/yyyy').format(temp.moveInDate)}'),
        if (temp.durationMonths != null) ...[
          const SizedBox(height: 4),
          Text('Duration: ${temp.durationMonths} months'),
        ],
        if (temp.note != null) ...[
          const SizedBox(height: 8),
          Text('Note: ${temp.note}'),
        ],
        const SizedBox(height: 8),
        const Text(
          'Awaiting confirmation.',
          style: TextStyle(color: AppColors.amberDark, fontWeight: FontWeight.w600),
        ),
      ];
    }
    if (contract != null) {
      return [
        const Text(
          'Contract details',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 12),
        Text('Room: ${contract.roomTitle}'),
        const SizedBox(height: 4),
        Text('Address: ${contract.roomAddress}'),
        const SizedBox(height: 8),
        Text('Owner: ${contract.ownerName}'),
        const SizedBox(height: 4),
        Text('Tenant: ${contract.tenantName} - ${contract.tenantPhone}'),
        const SizedBox(height: 8),
        Row(children: [const Text('Price: '), PriceTag(price: contract.price)]),
        if (contract.deposit != null) ...[
          const SizedBox(height: 4),
          Row(children: [const Text('Deposit: '), PriceTag(price: contract.deposit!)]),
        ],
        if (contract.electricityPrice != null) ...[
          const SizedBox(height: 4),
          Text('Electricity price: ${contract.electricityPrice}đ'),
        ],
        if (contract.waterPrice != null) ...[
          const SizedBox(height: 4),
          Text('Water price: ${contract.waterPrice}đ'),
        ],
        const SizedBox(height: 8),
        Text('Move-in date: ${DateFormat('dd/MM/yyyy').format(contract.moveInDate)}'),
        if (contract.durationMonths != null) ...[
          const SizedBox(height: 4),
          Text('Duration: ${contract.durationMonths} months'),
        ],
        if (contract.endDate != null) ...[
          const SizedBox(height: 4),
          Text('End date: ${DateFormat('dd/MM/yyyy').format(contract.endDate!)}'),
        ],
        if (contract.note != null) ...[
          const SizedBox(height: 8),
          Text('Note: ${contract.note}'),
        ],
        const SizedBox(height: 8),
        Text(
          'Status: ${contract.status == 'ACTIVE' ? 'Active' : 'Ended'}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ];
    }
    return const [];
  }
}
