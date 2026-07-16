import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/app_theme.dart';
import '../../models/call.dart';
import '../../state/auth_provider.dart';
import '../../state/call_repository.dart';
import '../../state/unread_messages_provider.dart';
import 'call_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// H18 (khach thue) / H32 (chu nha) - lich su cuoc goi, nho mau do.
class CallsHistoryScreen extends ConsumerStatefulWidget {
  const CallsHistoryScreen({super.key});

  @override
  ConsumerState<CallsHistoryScreen> createState() => _CallsHistoryScreenState();
}

class _CallsHistoryScreenState extends ConsumerState<CallsHistoryScreen> {
  List<Call> _calls = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final calls = await CallRepository.history();
    if (mounted) {
      setState(() {
        _calls = calls;
        _loading = false;
      });
    }
    // Loi 9 - xem lich su la coi nhu da xem cac cuoc goi nho, xoa badge.
    await CallRepository.markSeen();
    if (mounted) ref.read(missedCallsProvider.notifier).state = 0;
  }

  @override
  Widget build(BuildContext context) {
    final myId = ref
        .read(authControllerProvider.notifier)
        .currentUserOrNull
        ?.id;
    return Scaffold(
      appBar: AppBar(title: const Text('Calls')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _calls.isEmpty
          ? const Center(child: Text('No calls yet.'))
          : ListView.builder(
              itemCount: _calls.length,
              itemBuilder: (context, index) {
                final call = _calls[index];
                final isOther = call.callerId == myId
                    ? call.receiverId
                    : call.callerId;
                final otherName = call.callerId == myId
                    ? call.receiverName
                    : call.callerName;
                final missed = call.status == 'MISSED';
                return ListTile(
                  leading: Icon(
                    Icons.call,
                    color: missed ? AppColors.danger : AppColors.success,
                  ),
                  title: Text(
                    otherName,
                    style: TextStyle(
                      color: missed ? AppColors.danger : AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    DateFormat('dd/MM/yyyy HH:mm').format(call.startedAt),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.call),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CallScreen(
                          receiverId: isOther,
                          receiverName: otherName,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
