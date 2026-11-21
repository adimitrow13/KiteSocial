import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/pwrzone_widgets.dart';
import 'edit_profile_screen.dart';
import 'spot_detail_screen.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final AppState _state = AppState();

  Future<void> _confirmDeleteSession(KiteSession session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Изтриване на сесия'),
        content: Text(
          'Сигурни ли сте, че искате да изтриете сесията на ${session.spotName}?',
        ),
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
    if (confirmed == true) {
      try {
        await _state.deleteSession(session.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Сесията е изтрита.')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString())),
          );
        }
      }
    }
  }

  void _openClubSpot(SpotClub club) {
    final matches = _state.spots.where((s) => s.id == club.spotId);
    final spot = matches.isNotEmpty
        ? matches.first
        : Spot(
            id: club.spotId,
            name: club.spotName.isNotEmpty ? club.spotName : club.name,
            country: 'България',
            waterType: WaterTypeInfo.flat,
          );
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SpotDetailScreen(spot: spot)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        final user = _state.currentUser;
        final stats = _state.sessionStats;

        return RefreshIndicator(
          onRefresh: () async {
            await _state.loadMySessionsAndStats();
            await _state.loadMyClubs();
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
            children: [
              // User Header
              PwrCard(
                child: Column(
                  children: [
                    Row(
                      children: [
                        UserAvatar(
                          avatarUrl: user?.avatarUrl,
                          fallbackName: user?.fullName ?? 'Kiter',
                          radius: 32,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.fullName ?? 'Кайт Райдър',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '@${user?.username ?? 'kiter'}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: PwrZoneColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  VerifiedClubBadge(
                                    label: user?.skillLevelDisplay ?? 'Начинаещ',
                                    color: PwrZoneColors.primaryCyan,
                                    icon: Icons.workspace_premium_outlined,
                                  ),
                                  if (user?.homeSpotName != null)
                                    VerifiedClubBadge(
                                      label: user!.homeSpotName!,
                                      color: PwrZoneColors.oceanBlue,
                                      icon: Icons.place_outlined,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (user?.bio != null && user!.bio!.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          user.bio!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: PwrZoneColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const EditProfileScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Редактирай'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 4 Stat Cards (2x2 Grid)
              Row(
                children: [
                  Expanded(
                    child: _statCard(
                      label: 'Сесии',
                      value: '${stats.totalSessions}',
                      icon: Icons.kitesurfing,
                      color: PwrZoneColors.primaryCyan,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _statCard(
                      label: 'Часове на вода',
                      value: '${stats.totalHoursOnWater.toStringAsFixed(1)} ч',
                      icon: Icons.schedule,
                      color: PwrZoneColors.oceanBlue,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _statCard(
                      label: 'Рекорд WOO',
                      value: stats.maxJumpHeightRecord != null
                          ? '${stats.maxJumpHeightRecord!.toStringAsFixed(1)} m'
                          : '-',
                      icon: Icons.height,
                      color: PwrZoneColors.clubGold,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _statCard(
                      label: 'Любим спот',
                      value: stats.favoriteSpotName ?? '-',
                      icon: Icons.favorite_outline,
                      color: PwrZoneColors.verifiedEmerald,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // My Clubs
              const Text(
                'Моите клубове',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              if (_state.myClubs.isEmpty)
                const PwrCard(
                  child: Text(
                    'Все още не членувате в клуб. Разгледайте спотовете, за да се присъедините.',
                    style: TextStyle(color: PwrZoneColors.textMuted),
                  ),
                )
              else
                ..._state.myClubs.map(
                  (club) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: PwrCard(
                      onTap: () => _openClubSpot(club),
                      child: Row(
                        children: [
                          Icon(
                            club.isAdmin
                                ? Icons.star_outline
                                : Icons.verified,
                            color: club.isAdmin
                                ? PwrZoneColors.clubGold
                                : PwrZoneColors.verifiedEmerald,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  club.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  '${club.spotName} • ${club.isAdmin ? 'Администратор' : (club.isPendingMember ? 'Чака одобрение' : 'Член')}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: PwrZoneColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            color: PwrZoneColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 20),

              // My Sessions
              const Text(
                'Моите сесии',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              if (_state.isLoadingSessions && _state.mySessions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_state.mySessions.isEmpty)
                const PwrCard(
                  child: Text(
                    'Няма записани сесии. Използвайте таб "Сесия", за да запишете първата.',
                    style: TextStyle(color: PwrZoneColors.textMuted),
                  ),
                )
              else
                ..._state.mySessions.map(
                  (session) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: PwrCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      session.spotName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                    Text(
                                      '${PwrDateUtils.shortDate(session.sessionDate)} • ${session.durationMinutes} мин',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: PwrZoneColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Изтрий сесия',
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 20,
                                  color: PwrZoneColors.errorRose,
                                ),
                                onPressed: () => _confirmDeleteSession(session),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              VerifiedClubBadge(
                                label: session.boardTypeDisplay,
                                color: PwrZoneColors.primaryCyan,
                                icon: Icons.surfing,
                              ),
                              VerifiedClubBadge(
                                label:
                                    '${session.windSpeedKnots.toStringAsFixed(0)} kn',
                                color: PwrZoneColors.oceanBlue,
                                icon: Icons.air,
                              ),
                              VerifiedClubBadge(
                                label:
                                    '${session.kiteSize.toStringAsFixed(0)} m2',
                                color: PwrZoneColors.textSecondary,
                                icon: Icons.paragliding,
                              ),
                              if (session.maxJumpHeightMeters != null)
                                VerifiedClubBadge(
                                  label:
                                      'WOO ${session.maxJumpHeightMeters!.toStringAsFixed(1)}m',
                                  color: PwrZoneColors.clubGold,
                                  icon: Icons.height,
                                ),
                            ],
                          ),
                          if (session.notes != null &&
                              session.notes!.trim().isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              session.notes!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: PwrZoneColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _statCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return PwrCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: PwrZoneColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
