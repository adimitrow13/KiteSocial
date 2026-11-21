import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/pwrzone_widgets.dart';
import 'comments_screen.dart';
import 'listing_detail_screen.dart';
import 'public_profile_screen.dart';
import 'spot_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final AppState _state = AppState();

  @override
  void initState() {
    super.initState();
    _state.loadNotifications();
  }

  IconData _iconForType(String type) {
    final t = type.toLowerCase();
    if (t.contains('wind')) return Icons.air;
    if (t.contains('comment')) return Icons.chat_bubble_outline;
    if (t.contains('like')) return Icons.favorite_outline;
    if (t.contains('club')) return Icons.verified_outlined;
    if (t.contains('follow')) return Icons.person_add_alt_1_outlined;
    if (t.contains('listing') || t.contains('inquiry')) {
      return Icons.storefront_outlined;
    }
    return Icons.notifications_outlined;
  }

  Color _colorForType(String type) {
    final t = type.toLowerCase();
    if (t.contains('wind')) return PwrZoneColors.primaryCyan;
    if (t.contains('club')) return PwrZoneColors.clubGold;
    if (t.contains('like')) return PwrZoneColors.errorRose;
    if (t.contains('follow')) return PwrZoneColors.verifiedEmerald;
    return PwrZoneColors.oceanBlue;
  }

  Future<void> _handleTap(AppNotification notification) async {
    final targetId = notification.targetId;
    final kind = (notification.targetType ?? notification.type).toLowerCase();

    if (targetId == null || targetId.isEmpty) {
      if (notification.actorUserId != null && mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                PublicProfileScreen(userId: notification.actorUserId!),
          ),
        );
      }
      return;
    }

    if (kind.contains('spot') || kind.contains('wind')) {
      final matching = _state.spots.where((s) => s.id == targetId);
      if (matching.isNotEmpty && mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => SpotDetailScreen(spot: matching.first),
          ),
        );
        return;
      }
    }

    if (kind.contains('post') || kind.contains('comment') || kind.contains('like')) {
      final matching = _state.feedPosts.where((p) => p.id == targetId);
      if (matching.isNotEmpty && mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CommentsScreen(post: matching.first),
          ),
        );
        return;
      }
      if (mounted) Navigator.of(context).pop();
      return;
    }

    if (kind.contains('listing') || kind.contains('inquiry')) {
      final matching = _state.listings.where((l) => l.id == targetId);
      if (matching.isNotEmpty && mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ListingDetailScreen(listing: matching.first),
          ),
        );
        return;
      }
    }

    if (kind.contains('follow') || kind.contains('user')) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PublicProfileScreen(
            userId: notification.actorUserId ?? targetId,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Известия'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                await _state.markAllNotificationsRead();
              } catch (e) {
                if (mounted) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(e.toString())),
                  );
                }
              }
            },
            icon: const Icon(Icons.done_all, size: 18),
            label: const Text('Маркирай всички като прочетени'),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _state,
        builder: (context, _) {
          if (_state.isLoadingNotifications && _state.notifications.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (_state.notifications.isEmpty) {
            return const EmptyStateView(
              icon: Icons.notifications_none,
              title: 'Няма нови известия',
              subtitle:
                  'Тук ще виждате вятърни аларми, коментари, харесвания и клубни новини.',
            );
          }

          return RefreshIndicator(
            onRefresh: _state.loadNotifications,
            child: ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: _state.notifications.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = _state.notifications[index];
                final accent = _colorForType(item.type);
                return PwrCard(
                  onTap: () => _handleTap(item),
                  borderColor: item.isRead
                      ? PwrZoneColors.border
                      : PwrZoneColors.primaryCyan.withValues(alpha: 0.55),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(_iconForType(item.type), color: accent, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: item.isRead
                                          ? FontWeight.w600
                                          : FontWeight.w700,
                                      color: PwrZoneColors.textPrimary,
                                    ),
                                  ),
                                ),
                                if (!item.isRead)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: PwrZoneColors.primaryCyan,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.body,
                              style: const TextStyle(
                                fontSize: 13,
                                color: PwrZoneColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              PwrDateUtils.relativeTime(item.createdAtUtc),
                              style: const TextStyle(
                                fontSize: 11,
                                color: PwrZoneColors.textSubtle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
