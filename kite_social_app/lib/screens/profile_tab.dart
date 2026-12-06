import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/apple_widgets.dart';
import '../widgets/compose_sheet.dart';
import '../widgets/pwrzone_widgets.dart';
import 'edit_profile_screen.dart';
import 'login_screen.dart';
import 'spot_detail_screen.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final AppState _state = AppState();

  Future<void> _confirmDeleteSession(KiteSession session) async {
    final pz = context.pz;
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
              backgroundColor: pz.red,
              foregroundColor: Colors.white,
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
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(e.toString())));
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
      MaterialPageRoute(
        builder: (_) => SpotDetailScreen(spot: spot, initialTab: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;

    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        final user = _state.currentUser;
        final stats = _state.sessionStats;
        final isLightBeachMode = _state.themeMode == ThemeMode.light;
        final kites = user?.kites ?? const [9, 12];
        final savedCount =
            _state.feedPosts.where((p) => p.isSavedByCurrentUser).length;

        return SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              await _state.loadMySessionsAndStats();
              await _state.loadMyClubs();
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Профил',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                        color: pz.text,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        await _state.logout();
                        if (context.mounted) {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                          );
                        }
                      },
                      icon: Icon(Icons.logout_rounded, size: 18, color: pz.red),
                      label: Text(
                        'Изход',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: pz.red,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // User Profile Card
                PwrCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          RoleAvatar(
                            initials: user?.initials ?? 'PZ',
                            badgeType: user?.badgeType ?? 'none',
                            size: 56,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user?.fullName ?? 'Кайт Райдър',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: pz.text,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '@${user?.username ?? 'kiter'} · ${user?.skillLevelDisplay ?? 'Напреднал'}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: pz.textSecondary,
                                  ),
                                ),
                                if (user?.homeSpotName != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Спот: ${user!.homeSpotName}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: pz.accent,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (user?.bio != null && user!.bio!.trim().isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          user.bio!,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: pz.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: pz.bg,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Моите крила',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: pz.textSecondary,
                              ),
                            ),
                            Text(
                              kites.map((k) => '$k m²').join(' · '),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: pz.text,
                              ),
                            ),
                          ],
                        ),
                      ),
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
                          label: const Text('Редактирай профила'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 3-Column Metrics Strip
                PwrCard(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ProfileMetric(
                          label: 'Сесии',
                          value: '${stats.totalSessions}',
                          valueColor: pz.accent,
                        ),
                      ),
                      Container(width: 0.5, height: 32, color: pz.hairline),
                      Expanded(
                        child: _ProfileMetric(
                          label: 'На вода',
                          value:
                              '${stats.totalHoursOnWater.toStringAsFixed(1)} ч',
                          valueColor: pz.text,
                        ),
                      ),
                      Container(width: 0.5, height: 32, color: pz.hairline),
                      Expanded(
                        child: _ProfileMetric(
                          label: 'Рекорд WOO',
                          value: stats.maxJumpHeightRecord != null
                              ? '${stats.maxJumpHeightRecord!.toStringAsFixed(1)} m'
                              : '—',
                          valueColor: pz.gold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Light Beach Mode Toggle + Saved Count
                Container(
                  decoration: BoxDecoration(
                    color: pz.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: pz.hairline, width: 0.5),
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Светъл плажен режим',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: pz.text,
                                    ),
                                  ),
                                  Text(
                                    'Висок контраст за ярко слънце',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: pz.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch.adaptive(
                              value: isLightBeachMode,
                              activeTrackColor: pz.accent,
                              onChanged: (val) => _state.setThemeMode(
                                val ? ThemeMode.light : ThemeMode.dark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: Divider(height: 0.5, color: pz.hairline),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Запазени постове',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: pz.textSecondary,
                              ),
                            ),
                            Text(
                              '$savedCount',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: pz.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // My Clubs
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'Моите клубове',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: pz.text,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (_state.myClubs.isEmpty)
                  PwrCard(
                    child: Text(
                      'Все още не членувате в клуб. Разгледайте спотовете, за да се присъедините.',
                      style: TextStyle(color: pz.textSecondary),
                    ),
                  )
                else
                  for (final club in _state.myClubs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: PwrCard(
                        onTap: () => _openClubSpot(club),
                        child: Row(
                          children: [
                            Icon(
                              club.isAdmin
                                  ? Icons.star_outline_rounded
                                  : Icons.verified_rounded,
                              color: club.isAdmin ? pz.gold : pz.green,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    club.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: pz.text,
                                    ),
                                  ),
                                  Text(
                                    '${club.spotName} · ${club.isAdmin ? 'Администратор' : (club.isPendingMember ? 'Чака одобрение' : 'Член')}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: pz.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: pz.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                const SizedBox(height: 18),

                // My Sessions
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Моите сесии',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: pz.text,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => showComposeSheet(
                          context,
                          attachSession: true,
                        ),
                        icon: Icon(Icons.add_rounded, size: 18, color: pz.accent),
                        label: Text(
                          'Нова',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: pz.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (_state.isLoadingSessions && _state.mySessions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_state.mySessions.isEmpty)
                  PwrCard(
                    child: Text(
                      'Няма записани сесии. Натиснете "+ Нова", за да запишете първата.',
                      style: TextStyle(color: pz.textSecondary),
                    ),
                  )
                else
                  for (final session in _state.mySessions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: PwrCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        session.spotName,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          color: pz.text,
                                        ),
                                      ),
                                      Text(
                                        '${PwrDateUtils.shortDate(session.sessionDate)} · ${session.durationMinutes} мин',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: pz.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Изтрий сесия',
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                    color: pz.red,
                                  ),
                                  onPressed: () =>
                                      _confirmDeleteSession(session),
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
                                  color: pz.accent,
                                  icon: Icons.surfing_rounded,
                                ),
                                VerifiedClubBadge(
                                  label:
                                      '${session.windSpeedKnots.round()} kts',
                                  color: windColor(
                                    session.windSpeedKnots,
                                    pz.brightness,
                                  ),
                                  icon: Icons.air_rounded,
                                ),
                                VerifiedClubBadge(
                                  label: '${session.kiteSize.round()} m²',
                                  color: pz.textSecondary,
                                  icon: Icons.paragliding_rounded,
                                ),
                                if (session.maxJumpHeightMeters != null)
                                  VerifiedClubBadge(
                                    label:
                                        'WOO ${session.maxJumpHeightMeters!.toStringAsFixed(1)} m',
                                    color: pz.gold,
                                    icon: Icons.height_rounded,
                                  ),
                              ],
                            ),
                            if (session.notes != null &&
                                session.notes!.trim().isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                session.notes!,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: pz.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProfileMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _ProfileMetric({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: pz.textSecondary),
        ),
      ],
    );
  }
}
