import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/media_attach_dialog.dart';
import '../widgets/pwrzone_widgets.dart';
import 'comments_screen.dart';
import 'public_profile_screen.dart';
import 'spot_detail_screen.dart';

class FeedTab extends StatefulWidget {
  const FeedTab({super.key});

  @override
  State<FeedTab> createState() => _FeedTabState();
}

class _FeedTabState extends State<FeedTab> {
  final AppState _state = AppState();
  final _postController = TextEditingController();
  String? _selectedSpotId;
  String? _attachedMediaUrl;
  bool _isPublishing = false;

  @override
  void dispose() {
    _postController.dispose();
    super.dispose();
  }

  Future<void> _publishPost() async {
    final content = _postController.text.trim();
    if (content.isEmpty || _isPublishing) return;

    setState(() => _isPublishing = true);
    try {
      final mediaUrl = _attachedMediaUrl;
      await _state.createPost(
        content: content,
        spotId: _selectedSpotId,
        mediaUrl: mediaUrl,
        mediaItems: mediaUrl != null && mediaUrl.isNotEmpty
            ? [PostMedia(id: '', url: mediaUrl, mediaType: 'image', order: 0)]
            : null,
      );
      _postController.clear();
      if (mounted) {
        setState(() {
          _attachedMediaUrl = null;
          _selectedSpotId = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Публикацията е споделена във фийда.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  Future<void> _openSpotById(String spotId) async {
    final matches = _state.spots.where((s) => s.id == spotId);
    if (matches.isNotEmpty) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => SpotDetailScreen(spot: matches.first)),
      );
    }
  }

  Future<void> _confirmDeletePost(Post post) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Изтриване на публикация'),
        content: const Text('Сигурни ли сте, че искате да изтриете този пост?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Отказ'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: PwrZoneColors.errorRose,
              foregroundColor: PwrZoneColors.textPrimary,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Изтрий'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await _state.deletePost(post.id);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString())),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        final currentUserId = _state.currentUser?.id;
        final spots = _state.spots;
        final validSelectedSpot =
            _selectedSpotId != null && spots.any((s) => s.id == _selectedSpotId)
            ? _selectedSpotId
            : null;

        return RefreshIndicator(
          onRefresh: () => _state.loadFeed(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
            children: [
              // Static wind forecast summary banner (no blinking/pulsing animations)
              PwrCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                borderColor: PwrZoneColors.primaryCyan.withValues(alpha: 0.4),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: PwrZoneColors.verifiedEmerald.withValues(
                          alpha: 0.16,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.air,
                        color: PwrZoneColors.verifiedEmerald,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: PwrZoneColors.verifiedEmerald,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                'АКТИВЕН ВЯТЪР В РЕГИОНА',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: PwrZoneColors.verifiedEmerald,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            spots.isNotEmpty
                                ? 'Следете спотовете (${spots.length} активни локации) за актуални отчети и сесии.'
                                : 'Споделете вятърни условия от вашия спот днес.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: PwrZoneColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Composer card
              PwrCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _postController,
                      maxLines: 2,
                      minLines: 1,
                      decoration: const InputDecoration(
                        hintText: 'Споделете как духа вятърът днес...',
                        prefixIcon: Icon(Icons.edit_outlined),
                      ),
                    ),
                    if (_attachedMediaUrl != null &&
                        _attachedMediaUrl!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.image_outlined,
                            size: 16,
                            color: PwrZoneColors.primaryCyan,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _attachedMediaUrl!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: PwrZoneColors.primaryCyan,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 16),
                            onPressed: () =>
                                setState(() => _attachedMediaUrl = null),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String?>(
                            initialValue: validSelectedSpot,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              hintText: 'Спот (по избор)',
                              prefixIcon: Icon(Icons.place_outlined, size: 18),
                            ),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('Без избран спот'),
                              ),
                              ...spots.map(
                                (s) => DropdownMenuItem<String?>(
                                  value: s.id,
                                  child: Text(
                                    s.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (val) =>
                                setState(() => _selectedSpotId = val),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Прикачи снимка / Presign URL',
                          style: IconButton.styleFrom(
                            backgroundColor: PwrZoneColors.surfaceElevated,
                          ),
                          onPressed: () async {
                            final url = await showMediaAttachDialog(
                              context,
                              initialUrl: _attachedMediaUrl,
                              category: 'posts',
                            );
                            if (url != null && url.isNotEmpty) {
                              setState(() => _attachedMediaUrl = url);
                            }
                          },
                          icon: const Icon(
                            Icons.add_photo_alternate_outlined,
                            color: PwrZoneColors.primaryCyan,
                          ),
                        ),
                        const SizedBox(width: 6),
                        ElevatedButton.icon(
                          onPressed: _isPublishing ? null : _publishPost,
                          icon: _isPublishing
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: PwrZoneColors.scaffoldBg,
                                  ),
                                )
                              : const Icon(Icons.send, size: 16),
                          label: const Text('Публикувай'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Scope Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _scopeChip('Всички', 'all'),
                    const SizedBox(width: 8),
                    _scopeChip('Следвани', 'following'),
                    const SizedBox(width: 8),
                    _scopeChip('Със сесии', 'sessions'),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              if (_state.isLoadingFeed && _state.feedPosts.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_state.feedError != null && _state.feedPosts.isEmpty)
                StatusBanner(message: _state.feedError!)
              else if (_state.feedPosts.isEmpty)
                const EmptyStateView(
                  icon: Icons.dynamic_feed_outlined,
                  title: 'Няма намерени публикации',
                  subtitle:
                      'Бъдете първият, който ще сподели условията от водата.',
                )
              else
                ..._state.feedPosts.map(
                  (post) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildPostCard(post, currentUserId),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _scopeChip(String label, String scopeValue) {
    final selected = _state.feedScope == scopeValue;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => _state.loadFeed(scope: scopeValue),
    );
  }

  Widget _buildPostCard(Post post, String? currentUserId) {
    final isOwnPost = currentUserId != null && post.userId == currentUserId;
    final mediaUrl = post.primaryMediaUrl;

    return PwrCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PublicProfileScreen(userId: post.userId),
                  ),
                ),
                child: Row(
                  children: [
                    UserAvatar(
                      avatarUrl: post.userAvatarUrl,
                      fallbackName: post.userName,
                      radius: 19,
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          post.userName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          PwrDateUtils.relativeTime(post.createdAtUtc),
                          style: const TextStyle(
                            fontSize: 11,
                            color: PwrZoneColors.textSubtle,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (post.spotName != null)
                GestureDetector(
                  onTap: post.spotId != null
                      ? () => _openSpotById(post.spotId!)
                      : null,
                  child: VerifiedClubBadge(
                    label: post.spotName!,
                    color: PwrZoneColors.primaryCyan,
                    icon: Icons.place_outlined,
                  ),
                ),
              if (isOwnPost) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Изтрий публикация',
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 19,
                    color: PwrZoneColors.errorRose,
                  ),
                  onPressed: () => _confirmDeletePost(post),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            post.content,
            style: const TextStyle(
              fontSize: 14,
              height: 1.4,
              color: PwrZoneColors.textPrimary,
            ),
          ),
          if (post.kiteSessionId != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: PwrZoneColors.clubGold.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: PwrZoneColors.clubGold.withValues(alpha: 0.35),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.kitesurfing,
                    size: 16,
                    color: PwrZoneColors.clubGold,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Прикачена кайт сесия',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: PwrZoneColors.clubGold,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (mediaUrl != null) ...[
            const SizedBox(height: 10),
            PwrMediaPreview(url: mediaUrl),
          ],
          const SizedBox(height: 10),
          const Divider(),
          const SizedBox(height: 4),
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _state.toggleLike(post.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        post.isLikedByCurrentUser
                            ? Icons.favorite
                            : Icons.favorite_border,
                        size: 20,
                        color: post.isLikedByCurrentUser
                            ? PwrZoneColors.errorRose
                            : PwrZoneColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${post.likesCount}',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: post.isLikedByCurrentUser
                              ? PwrZoneColors.errorRose
                              : PwrZoneColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => CommentsScreen(post: post)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.chat_bubble_outline,
                        size: 19,
                        color: PwrZoneColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${post.commentsCount} коментара',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: PwrZoneColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
