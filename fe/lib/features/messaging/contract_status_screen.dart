import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/app_theme.dart';
import '../../models/notification.dart';
import '../../state/notification_repository.dart';
import 'contract_detail_screen.dart';

/// H20B (chua thue) / H27A (danh sach the thong bao xanh/vang/do) - phia khach thue.
/// H27B (chi tiet hop dong) da tach thanh man hinh rieng, xem contract_detail_screen.dart.
class ContractStatusScreen extends StatefulWidget {
  final int roomId;

  const ContractStatusScreen({super.key, required this.roomId});

  @override
  State<ContractStatusScreen> createState() => _ContractStatusScreenState();
}

class _ContractStatusScreenState extends State<ContractStatusScreen> {
  List<AppNotification> _notifications = [];
  bool _loading = true;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final notifications = await NotificationRepository.list();
    // Nang cap 1 (2026-07-14) - cu->moi, hop dong moi nhat luon o cuoi danh sach.
    final relevant =
        notifications.where((n) => n.roomId == widget.roomId).toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    if (mounted) {
      setState(() {
        _notifications = relevant;
        _loading = false;
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  Color _colorFor(String type) {
    switch (type) {
      case 'CONTRACT_NEW':
        return AppColors.primarySurface;
      case 'CONTRACT_AMEND':
        return AppColors.amberSurface;
      default:
        return AppColors.dangerSurface;
    }
  }

  Color _accentFor(String type) {
    switch (type) {
      case 'CONTRACT_NEW':
        return AppColors.primary;
      case 'CONTRACT_AMEND':
        return AppColors.amberDark;
      default:
        return AppColors.danger;
    }
  }

  Future<void> _openDetail(AppNotification n) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ContractDetailScreen(notification: n)),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contract')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
          ? const Center(child: Text('No notifications.'))
          : ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _notifications.length,
              itemBuilder: (context, index) {
                final n = _notifications[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  color: _colorFor(n.type),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.circle, size: 10, color: _accentFor(n.type)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                n.title,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            Text(
                              DateFormat('dd/MM HH:mm').format(n.createdAt),
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                        if (n.content != null) ...[
                          const SizedBox(height: 6),
                          Text(n.content!),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => _openDetail(n),
                              child: const Text('Details'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
