import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/pwrzone_widgets.dart';

class PublicProfileScreen extends StatefulWidget {
  final String userId;

  const PublicProfileScreen({super.key, required this.userId});

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  PublicUserProfile? _profile;
  List<Post> _userPosts = [];
  bool _isLoading = true;
  bool _isTogglingFollow = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiService().getPublicProfile(widget.userId),
        ApiService().getFeed(userId: widget.userId),
      ]);
      if (mounted) {
        setState(() {
          _profile = results[0] as PublicUserProfile;
          _userPosts = results[1] as List<Post>;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleFollow() async {
    final profile = _profile;
    if (profile == null || _isTogglingFollow) return;
    setState(() => _isTogglingFollow = true);
    try {
      final res = await ApiService().toggleFollow(
        profile.id,
        currentlyFollowing: profile.isFollowedByCurrentUser,
      );
      if (mounted) {
        setState(() {
          _profile = profile.copyWith(
            isFollowedByCurrentUser: res.isFollowing,
            followersCount: res.followersCount,
          );
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isTogglingFollow = false);
    }
  }

  Future<void> _showFollowList({required bool followers}) async {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => FutureBuilder<List<UserSummary>>(
        future: ApiService().getFollowList(widget.userId, followers: followers),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 220,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final users = snap.data ?? [];
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  followers ? 'Последователи' : 'Следвани',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                if (users.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'Няма потребители в списъка.',
                        style: TextStyle(color: PwrZoneColors.textMuted),
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: users.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (ctx, idx) {
                        final u = users[idx];
                        return ListTile(
                          leading: UserAvatar(
                            avatarUrl: u.avatarUrl,
                            fallbackName: u.fullName,
                          ),
                          title: Text(u.fullName),
                          subtitle: Text('@${u.username}'),
                          trailing: Text(
                            SkillLevelInfo.label(u.skillLevel),
                            style: const TextStyle(
                              fontSize: 12,
                              color: PwrZoneColors.primaryCyan,
                            ),
                          ),
                          onTap: () {
                            Navigator.of(ctx).pop();
                            if (u.id != widget.userId) {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      PublicProfileScreen(userId: u.id),
                                ),
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOwnProfile = AppState().currentUser?.id == widget.userId;

    return Scaffold(
      appBar: AppBar(title: Text(_profile?.fullName ?? 'Профил на райдър')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || _profile == null
          ? EmptyStateView(
              icon: Icons.person_off_outlined,
              title: 'Профилът не може да бъде зареден',
              subtitle: _error,
              action: ElevatedButton(
                onPressed: _load,
                child: const Text('Опитай отново'),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  PwrCard(
                    child: Column(
                      children: [
                        UserAvatar(
                          avatarUrl: _profile!.avatarUrl,
                          fallbackName: _profile!.fullName,
                          radius: 36,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _profile!.fullName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '@${_profile!.username}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: PwrZoneColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            VerifiedClubBadge(
                              label: _profile!.skillLevelDisplay,
                              color: PwrZoneColors.primaryCyan,
                              icon: Icons.workspace_premium_outlined,
                            ),
                            if (_profile!.homeSpotName != null)
                              VerifiedClubBadge(
                                label: _profile!.homeSpotName!,
                                color: PwrZoneColors.oceanBlue,
                                icon: Icons.place_outlined,
                              ),
                          ],
                        ),
                        if (_profile!.bio != null &&
                            _profile!.bio!.trim().isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            _profile!.bio!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              color: PwrZoneColors.textSecondary,
                            ),
                          ),
                        ],
                        if (!isOwnProfile) ...[
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: _profile!.isFollowedByCurrentUser
                                ? OutlinedButton.icon(
                                    onPressed:
                                        _isTogglingFollow ? null : _toggleFollow,
                                    icon: const Icon(Icons.check),
                                    label: const Text('Следвате го'),
                                  )
                                : ElevatedButton.icon(
                                    onPressed:
                                        _isTogglingFollow ? null : _toggleFollow,
                                    icon: const Icon(Icons.person_add_outlined),
                                    label: const Text('Последвай'),
                                  ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _counterTile(
                          label: 'Последователи',
                          value: '${_profile!.followersCount}',
                          onTap: () => _showFollowList(followers: true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _counterTile(
                          label: 'Следвани',
                          value: '${_profile!.followingCount}',
                          onTap: () => _showFollowList(followers: false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _counterTile(
                          label: 'Сесии',
                          value: '${_profile!.sessionsCount}',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _counterTile(
                          label: 'WOO',
                          value: _profile!.maxJumpHeightRecord != null
                              ? '${_profile!.maxJumpHeightRecord!.toStringAsFixed(1)}m'
                              : '-',
                          highlightColor: PwrZoneColors.clubGold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Публикации',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  if (_userPosts.isEmpty)
                    const PwrCard(
                      child: Text(
                        'Този райдър все още няма публикации.',
                        style: TextStyle(color: PwrZoneColors.textMuted),
                      ),
                    )
                  else
                    ..._userPosts.map(
                      (post) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: PwrCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (post.spotName != null)
                                    VerifiedClubBadge(
                                      label: post.spotName!,
                                      color: PwrZoneColors.primaryCyan,
                                      icon: Icons.place_outlined,
                                    ),
                                  const Spacer(),
                                  Text(
                                    PwrDateUtils.relativeTime(
                                      post.createdAtUtc,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: PwrZoneColors.textSubtle,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                post.content,
                                style: const TextStyle(fontSize: 14),
                              ),
                              if (post.primaryMediaUrl != null) ...[
                                const SizedBox(height: 10),
                                PwrMediaPreview(
                                  url: post.primaryMediaUrl!,
                                  height: 160,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _counterTile({
    required String label,
    required String value,
    VoidCallback? onTap,
    Color highlightColor = PwrZoneColors.primaryCyan,
  }) {
    return PwrCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      onTap: onTap,
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: highlightColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: PwrZoneColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
