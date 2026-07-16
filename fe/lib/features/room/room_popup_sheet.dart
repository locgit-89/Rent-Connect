import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../models/rating.dart';
import '../../models/room.dart';
import '../../state/auth_provider.dart';
import '../../state/favorite_repository.dart';
import '../../state/rating_repository.dart';
import '../../state/room_repository.dart';
import '../../shared/utils/app_notice.dart';
import '../../shared/widgets/price_tag.dart';
import '../../shared/widgets/star_rating.dart';
import '../auth/register_screen.dart';
import '../calling/call_screen.dart';
import '../messaging/chat_screen.dart';
import 'comment_sheet.dart';
import 'room_detail_screen.dart';

/// H2 (tu H1) / H13 (tu H10) - popup xem phong khi bam icon ngoi nha tren ban do.
class RoomPopupSheet extends ConsumerStatefulWidget {
  final int roomId;
  final VoidCallback? onChanged;

  const RoomPopupSheet({super.key, required this.roomId, this.onChanged});

  @override
  ConsumerState<RoomPopupSheet> createState() => _RoomPopupSheetState();
}

class _RoomPopupSheetState extends ConsumerState<RoomPopupSheet> {
  Room? _room;
  RatingSummary? _rating;
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final room = await RoomRepository.detail(widget.roomId);
    final rating = await RatingRepository.summary(widget.roomId);
    if (mounted) {
      setState(() {
        _room = room;
        _rating = rating;
      });
    }
  }

  bool get _isLoggedIn => ref.read(authControllerProvider) is AuthLoggedIn;

  void _requireLogin(VoidCallback action) {
    if (!_isLoggedIn) {
      Navigator.of(context).pop();
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const RegisterScreen()));
      return;
    }
    action();
  }

  Future<void> _toggleFavorite() async {
    final room = _room!;
    if (room.favorite) {
      await FavoriteRepository.remove(room.id);
    } else {
      await FavoriteRepository.add(room.id);
    }
    await _load();
    widget.onChanged?.call();
  }

  /// Yeu cau 5 (2026-07-12) - chi ai da/dang thue phong hoac chu nha moi
  /// duoc danh gia; backend tra 403 neu chua tung thue, hien SnackBar ro
  /// rang thay vi de loi im lang.
  Future<void> _rate(int stars) async {
    try {
      final summary = await RatingRepository.rate(_room!.id, stars);
      if (mounted) setState(() => _rating = summary);
    } on ApiException catch (e) {
      if (mounted) {
        showAppNotice(context, e.message, isError: true);
      }
    }
  }

  void _openComments() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => CommentSheet(roomId: widget.roomId),
    );
  }

  void _call() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CallScreen(
          receiverId: _room!.ownerId,
          receiverName: _room!.ownerName,
        ),
      ),
    );
  }

  void _message() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          otherUserId: _room!.ownerId,
          otherUserName: _room!.ownerName,
          roomId: _room!.id,
        ),
      ),
    );
  }

  void _openDetail() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RoomDetailScreen(roomId: widget.roomId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.72;
    final room = _room;

    return GestureDetector(
      onVerticalDragEnd: (details) {
        if (details.primaryVelocity != null &&
            details.primaryVelocity! < -250) {
          _openDetail();
        }
      },
      child: Container(
        height: height,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: room == null
            ? const Center(child: CircularProgressIndicator())
            : ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: room.images.isEmpty
                          ? Container(
                              color: AppColors.background,
                              child: const Icon(
                                Icons.image,
                                size: 64,
                                color: AppColors.textSecondary,
                              ),
                            )
                          : PageView(
                              controller: _pageController,
                              children: room.images
                                  .map(
                                    (url) => Image.network(
                                      AppConstants.fullUrl(url),
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                  .toList(),
                            ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 6,
                      child: Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white70,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (!room.owner)
                              IconButton(
                                icon: Icon(
                                  room.favorite
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: AppColors.danger,
                                ),
                                onPressed: () => _requireLogin(_toggleFavorite),
                              ),
                            IconButton(
                              icon: const Icon(
                                Icons.comment,
                                color: Colors.white,
                              ),
                              onPressed: () => _requireLogin(_openComments),
                            ),
                            PriceTag(
                              price: room.price,
                              precomputedLabel: room.priceLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (!room.owner)
                              IconButton(
                                icon: const Icon(
                                  Icons.star,
                                  color: Colors.amber,
                                ),
                                onPressed: () => _requireLogin(
                                  () => _showStarPicker(context),
                                ),
                              ),
                            if (!room.owner)
                              IconButton(
                                icon: const Icon(
                                  Icons.call,
                                  color: Colors.white,
                                ),
                                onPressed: () => _requireLogin(_call),
                              ),
                            if (!room.owner)
                              IconButton(
                                icon: const Icon(
                                  Icons.message,
                                  color: Colors.white,
                                ),
                                onPressed: () => _requireLogin(_message),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (_rating != null)
                      Positioned(
                        top: 16,
                        right: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star,
                                color: Colors.amber,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${_rating!.average.toStringAsFixed(1)} (${_rating!.count})',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  void _showStarPicker(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        content: StarRating(
          value: (_rating?.myStars ?? 0).toDouble(),
          onChanged: (stars) {
            Navigator.of(context).pop();
            _rate(stars);
          },
        ),
      ),
    );
  }
}
