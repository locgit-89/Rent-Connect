import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/app_theme.dart';
import '../../models/comment.dart';
import '../../shared/utils/app_notice.dart';
import '../../state/comment_repository.dart';

/// H24 (dang/tra loi binh luan), H24B (sua/xoa cua minh), H24C (tra loi/bao cao nguoi khac), H24D (hien thi tra loi).
class CommentSheet extends StatefulWidget {
  final int roomId;

  const CommentSheet({super.key, required this.roomId});

  @override
  State<CommentSheet> createState() => _CommentSheetState();
}

class _CommentSheetState extends State<CommentSheet> {
  List<RoomComment> _comments = [];
  final _inputController = TextEditingController();
  RoomComment? _replyTo;
  int? _editingId;
  bool _loading = true;
  bool _canComment = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      CommentRepository.list(widget.roomId),
      CommentRepository.canComment(widget.roomId),
    ]);
    if (mounted) {
      setState(() {
        _comments = results[0] as List<RoomComment>;
        _canComment = results[1] as bool;
        _loading = false;
      });
    }
  }

  Future<void> _submit() async {
    final content = _inputController.text.trim();
    if (content.isEmpty) return;
    try {
      if (_editingId != null) {
        await CommentRepository.update(_editingId!, content);
      } else {
        await CommentRepository.create(
          widget.roomId,
          content,
          parentCommentId: _replyTo?.id,
        );
      }
    } on Exception catch (e) {
      if (mounted) {
        showAppNotice(context, e.toString(), isError: true);
      }
      return;
    }
    _inputController.clear();
    setState(() {
      _replyTo = null;
      _editingId = null;
    });
    _load();
  }

  void _onTapMine(RoomComment c) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Container(
          color: AppColors.primarySurface,
          child: Wrap(
            children: [
              ListTile(
                title: const Text('Edit'),
                onTap: () {
                  Navigator.of(context).pop();
                  setState(() {
                    _editingId = c.id;
                    _inputController.text = c.content;
                  });
                },
              ),
              ListTile(
                title: const Text('Delete'),
                onTap: () async {
                  Navigator.of(context).pop();
                  await CommentRepository.delete(c.id);
                  _load();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onTapOthers(RoomComment c) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              title: const Text('Reply'),
              onTap: () {
                Navigator.of(context).pop();
                setState(() => _replyTo = c);
              },
            ),
            ListTile(
              title: const Text('Report'),
              onTap: () {
                Navigator.of(context).pop();
                _showReportDialog(c);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showReportDialog(RoomComment c) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Report comment'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(hintText: 'Describe the violation...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await CommentRepository.reportComment(
                c.id,
                reasonController.text.trim(),
              );
              if (mounted) {
                showAppNotice(context, 'Report sent to admin');
              }
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }

  Widget? _roleChip(RoomComment c) {
    if (c.authorRole == 'OWNER') {
      return _chip('Owner', AppColors.primary);
    }
    if (c.authorRole == 'TENANT') {
      return _chip('Past tenant', AppColors.success);
    }
    return null;
  }

  Widget _chip(String label, Color color) => Container(
    margin: const EdgeInsets.only(left: 6),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      label,
      style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600),
    ),
  );

  Widget _commentTile(RoomComment c, {bool isReply = false}) {
    return Padding(
      padding: EdgeInsets.only(left: isReply ? 32 : 0, top: 6, bottom: 6),
      child: GestureDetector(
        onTap: !_canComment
            ? null
            : () => c.mine ? _onTapMine(c) : _onTapOthers(c),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: c.mine ? AppColors.primarySurface : AppColors.background,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    c.userName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (_roleChip(c) != null) _roleChip(c)!,
                ],
              ),
              Text(c.content),
              Text(
                DateFormat('dd/MM/yyyy HH:mm').format(c.createdAt),
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
              ...c.replies.map((r) => _commentTile(r, isReply: true)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.75,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Comments',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        children: _comments
                            .map((c) => _commentTile(c))
                            .toList(),
                      ),
              ),
              if (!_loading && !_canComment)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Text(
                    'Only past tenants and the owner may comment on this room.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                ),
              if (_canComment) ...[
                if (_replyTo != null)
                  Container(
                    color: AppColors.primarySurface,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('Replying to: ${_replyTo!.userName}'),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => setState(() => _replyTo = null),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _inputController,
                          decoration: const InputDecoration(
                            hintText: 'Type a comment...',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.send),
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
