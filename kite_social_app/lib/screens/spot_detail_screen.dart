import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../utils/wind_math.dart';
import '../widgets/apple_widgets.dart';
import '../widgets/compose_sheet.dart';
import '../widgets/pwrzone_widgets.dart';
import '../widgets/wind_map_card.dart';
import 'register_club_screen.dart';

class SpotDetailScreen extends StatefulWidget {
  final Spot spot;
  final int initialTab; // 0: Прогноза, 1: Клуб, 2: Сесии, 3: Инфо

  const SpotDetailScreen({
    super.key,
    required this.spot,
    this.initialTab = 0,
  });

  @override
  State<SpotDetailScreen> createState() => _SpotDetailScreenState();
}

class _SpotDetailScreenState extends State<SpotDetailScreen> {
  final AppState _state = AppState();

  late int _topTabIndex;
  SpotClub? _club;
  bool _isLoadingClub = true;
  bool _isJoining = false;

  List<ClubAnnouncement> _announcements = [];
  List<ChatMessage> _clubMessages = [];
  List<ClubMemberRequest> _pendingRequests = [];
  List<KiteSession> _spotSessions = [];
  bool _isLoadingSessions = true;

  int _clubSubTab = 0; // 0: Обяви, 1: Клубен чат, 2: Админ
  final _announcementController = TextEditingController();
  final _clubChatController = TextEditingController();
  Timer? _clubChatTimer;

  @override
  void initState() {
    super.initState();
    _topTabIndex = widget.initialTab.clamp(0, 3);
    _state.loadSpotForecast(widget.spot);
    _loadClub();
    _loadSpotSessions();
    _clubChatTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) {
        if (_club != null &&
            _club!.isApprovedMember &&
            _topTabIndex == 1 &&
            _clubSubTab == 1) {
          _loadClubChat(_club!.id, silent: true);
        }
      },
    );
  }

  @override
  void dispose() {
    _clubChatTimer?.cancel();
    _announcementController.dispose();
    _clubChatController.dispose();
    super.dispose();
  }

  Future<void> _loadClub() async {
    setState(() => _isLoadingClub = true);
    try {
      final club = await _state.refreshClubForSpot(widget.spot.id);
      if (mounted) {
        setState(() => _club = club);
      }
      if (club != null) {
        await _loadAnnouncements(club.id);
        if (club.isApprovedMember) {
          await _loadClubChat(club.id);
        }
        if (club.isAdmin) {
          await _loadRequests(club.id);
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoadingClub = false);
    }
  }

  Future<void> _loadAnnouncements(String clubId) async {
    try {
      final list = await ApiService().getClubAnnouncements(clubId);
      if (mounted) setState(() => _announcements = list);
    } catch (_) {}
  }

  Future<void> _loadClubChat(String clubId, {bool silent = false}) async {
    try {
      final msgs = await ApiService().getClubChat(clubId);
      if (mounted) setState(() => _clubMessages = msgs);
    } catch (_) {}
  }

  Future<void> _loadRequests(String clubId) async {
    try {
      final reqs = await ApiService().getClubRequests(clubId);
      if (mounted) setState(() => _pendingRequests = reqs);
    } catch (_) {}
  }

  Future<void> _loadSpotSessions() async {
    setState(() => _isLoadingSessions = true);
    try {
      final sessions = await ApiService().getSpotSessions(widget.spot.id);
      if (mounted) setState(() => _spotSessions = sessions);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoadingSessions = false);
    }
  }

  Future<void> _toggleWindAlert() async {
    try {
      final enabled = await _state.toggleWindAlert(widget.spot.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              enabled
                  ? 'Активирахте известие за силен вятър на ${widget.spot.name}.'
                  : 'Изключихте вятърното известие за ${widget.spot.name}.',
            ),
          ),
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

  Future<void> _joinClub() async {
    final club = _club;
    if (club == null || _isJoining) return;
    setState(() => _isJoining = true);
    try {
      final res = await ApiService().joinClub(club.id);
      await _loadClub();
      if (mounted) {
        final msg = res.status.toLowerCase() == 'approved'
            ? 'Добре дошли в ${club.name}!'
            : 'Заявката за членство е изпратена за одобрение.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _isJoining = false);
    }
  }

  Future<void> _postAnnouncement() async {
    final club = _club;
    final text = _announcementController.text.trim();
    if (club == null || text.isEmpty) return;
    try {
      final created = await ApiService().postClubAnnouncement(club.id, text);
      _announcementController.clear();
      if (mounted) {
        setState(() => _announcements = [created, ..._announcements]);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _sendClubMessage() async {
    final club = _club;
    final text = _clubChatController.text.trim();
    if (club == null || text.isEmpty) return;
    try {
      final sent = await ApiService().sendClubMessage(club.id, text);
      _clubChatController.clear();
      if (mounted) {
        setState(() => _clubMessages = [..._clubMessages, sent]);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _decideRequest(ClubMemberRequest req, bool approve) async {
    final club = _club;
    if (club == null) return;
    try {
      await ApiService().decideClubRequest(
        club.id,
        req.userId,
        approve: approve,
      );
      await _loadClub();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _changeAccessMode(String nextMode) async {
    final club = _club;
    if (club == null) return;
    try {
      await ApiService().updateClubMode(club.id, nextMode);
      await _loadClub();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  String _distanceLabel(Spot spot) {
    final user = _state.currentUser;
    if (user == null || spot.latitude == null || spot.longitude == null) {
      return '';
    }
    final km = WindMath.haversineKm(
      user.locationLat,
      user.locationLon,
      spot.latitude!,
      spot.longitude!,
    );
    return WindMath.formatDistanceLabel(km, spot.country);
  }

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;
    final spot = widget.spot;

    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        final hasAlert = _state.windAlertSpotIds.contains(spot.id);
        final isFav = _state.favoriteSpotIds.contains(spot.id);
        final currentWind = _state.getCurrentWind(spot);
        final offshore = _state.isSpotOffshore(spot) == true;
        final dist = _distanceLabel(spot);

        return Scaffold(
          backgroundColor: pz.bg,
          appBar: AppBar(
            backgroundColor: pz.glassBg,
            title: Text(
              spot.shortName,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: pz.text,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Любим спот',
                icon: Icon(
                  isFav ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: isFav ? pz.gold : pz.textSecondary,
                ),
                onPressed: () {
                  _state.toggleFavoriteSpot(spot.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isFav ? 'Премахнат от любими' : 'Добавен в любими',
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: hasAlert
                    ? 'Изключи вятърно известие'
                    : 'Включи вятърно известие',
                icon: Icon(
                  hasAlert
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  color: hasAlert ? pz.gold : pz.textSecondary,
                ),
                onPressed: _toggleWindAlert,
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(0.5),
              child: Divider(height: 0.5, color: pz.hairline),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
            children: [
              // Spot Header Info
              Text(
                spot.name,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: pz.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${spot.region != null ? '${spot.region}, ' : ''}${spot.country}${dist.isNotEmpty ? ' · $dist' : ''}',
                style: TextStyle(fontSize: 13, color: pz.textSecondary),
              ),
              const SizedBox(height: 2),
              Text(
                'Работи при ${spot.bestWindDirections ?? '-'} · ${spot.waterTypeDisplay}',
                style: TextStyle(fontSize: 12, color: pz.textMuted),
              ),
              if (offshore && currentWind != null) ...[
                const SizedBox(height: 12),
                OffshoreWarningBanner(
                  currentDir: currentWind.dir,
                  allowedDirs: WindMath.parseAllowedDirs(
                    spot.bestWindDirections ?? '',
                  ),
                ),
              ],
              const SizedBox(height: 14),
              AppleSegmentedControl(
                options: const ['Прогноза', 'Клуб', 'Сесии', 'Инфо'],
                activeIndex: _topTabIndex,
                onChanged: (idx) => setState(() => _topTabIndex = idx),
              ),
              const SizedBox(height: 16),

              if (_topTabIndex == 0) _buildForecastSection(spot),
              if (_topTabIndex == 1) _buildClubSection(),
              if (_topTabIndex == 2) _buildSessionsSection(),
              if (_topTabIndex == 3) _buildInfoSection(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildForecastSection(Spot spot) {
    final pz = context.pz;
    final fit = _state.computeSpotKiteFit(spot);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (fit != null && fit.score > 0) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: pz.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: pz.hairline, width: 0.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text.rich(
                  TextSpan(
                    style: TextStyle(fontSize: 13, color: pz.text),
                    children: [
                      const TextSpan(text: 'За теб сега: '),
                      TextSpan(
                        text: '${fit.pickKite}-ката',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: ' · ${spot.onWater} на вода'),
                    ],
                  ),
                ),
                Text(
                  fit.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: windColor(fit.kts, pz.brightness),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        WindMapCard(spot: spot),
      ],
    );
  }

  Widget _buildClubSection() {
    final pz = context.pz;
    if (_isLoadingClub) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final club = _club;
    if (club == null) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: pz.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: pz.hairline, width: 0.5),
        ),
        child: Column(
          children: [
            Text(
              'Няма официален клуб',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: pz.text,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Този спот все още няма регистрирана кайт база.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: pz.textSecondary),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () async {
                final created = await Navigator.of(context).push<SpotClub?>(
                  MaterialPageRoute(
                    builder: (_) => RegisterClubScreen(spot: widget.spot),
                  ),
                );
                if (created != null) _loadClub();
              },
              child: const Text('Регистрирай клуб'),
            ),
          ],
        ),
      );
    }

    final subOptions = [
      'Обяви',
      'Клубен чат',
      if (club.isAdmin) 'Админ',
    ];
    final safeSub = _clubSubTab.clamp(0, subOptions.length - 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: pz.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: pz.gold.withValues(alpha: 0.4), width: 0.8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  RoleAvatar(
                    initials: club.name.isNotEmpty
                        ? club.name.substring(0, club.name.length >= 2 ? 2 : 1).toUpperCase()
                        : 'К',
                    badgeType: 'club',
                    size: 44,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                club.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: pz.text,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const RoleBadge(badgeType: 'club'),
                          ],
                        ),
                        Text(
                          '${club.membersCount} членове · ${club.isOpenAccess ? 'Свободен достъп' : 'С одобрение'}',
                          style: TextStyle(
                            fontSize: 12,
                            color: pz.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (club.description.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  club.description,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: pz.textSecondary,
                  ),
                ),
              ],
              if (!club.isApprovedMember) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed:
                        club.isPendingMember || _isJoining ? null : _joinClub,
                    child: Text(
                      club.isPendingMember
                          ? 'Заявката очаква одобрение'
                          : (club.isOpenAccess
                              ? 'Присъедини се към клуба'
                              : 'Изпрати заявка за членство'),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppleSegmentedControl(
          options: subOptions,
          activeIndex: safeSub,
          onChanged: (idx) => setState(() => _clubSubTab = idx),
        ),
        const SizedBox(height: 12),
        if (safeSub == 0) _buildAnnouncementsPanel(club),
        if (safeSub == 1) _buildClubChatPanel(club),
        if (safeSub == 2 && club.isAdmin) _buildClubAdminPanel(club),
      ],
    );
  }

  Widget _buildAnnouncementsPanel(SpotClub club) {
    final pz = context.pz;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (club.isAdmin) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: pz.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: pz.hairline, width: 0.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _announcementController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Нова официална обява към членовете...',
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: _postAnnouncement,
                  child: const Text('Публикувай обява'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (_announcements.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: pz.card,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Все още няма клубни обяви.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: pz.textSecondary),
            ),
          )
        else
          for (final a in _announcements)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: pz.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: pz.hairline, width: 0.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Text(
                              club.name,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: pz.gold,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const RoleBadge(badgeType: 'club', size: 14),
                          ],
                        ),
                        Text(
                          PwrDateUtils.relativeTime(a.createdAtUtc),
                          style: TextStyle(fontSize: 11, color: pz.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      a.content,
                      style: TextStyle(fontSize: 14, height: 1.4, color: pz.text),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => showQuoteSheet(
                        context,
                        PostQuote(
                          kind: 'announcement',
                          refId: widget.spot.id,
                          author: club.name,
                          badgeType: 'club',
                          title:
                              'Клубна обява · ${PwrDateUtils.timeOnly(a.createdAtUtc)}',
                          meta: a.content,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: Icon(
                        Icons.format_quote_rounded,
                        size: 16,
                        color: pz.accent,
                      ),
                      label: Text(
                        'Цитирай във Фийда',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: pz.accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildClubChatPanel(SpotClub club) {
    final pz = context.pz;
    if (!club.isApprovedMember) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: pz.card,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          'Заключен чат: присъединете се към клуба, за да участвате в клубния чат.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: pz.textSecondary),
        ),
      );
    }

    final currentUserId = _state.currentUser?.id;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pz.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: pz.hairline, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_clubMessages.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'Все още няма съобщения в клубния чат.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: pz.textSecondary),
              ),
            )
          else
            for (final msg in _clubMessages)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Align(
                  alignment: msg.senderId == currentUserId
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: msg.senderId == currentUserId
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      if (msg.senderId != currentUserId)
                        Padding(
                          padding: const EdgeInsets.only(left: 10, bottom: 2),
                          child: Text(
                            '${msg.senderName} · ${PwrDateUtils.timeOnly(msg.createdAtUtc)}',
                            style: TextStyle(
                              fontSize: 11,
                              color: pz.textSecondary,
                            ),
                          ),
                        ),
                      Container(
                        constraints: const BoxConstraints(maxWidth: 270),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: msg.senderId == currentUserId
                              ? pz.accent
                              : pz.bubbleIn,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          msg.content,
                          style: TextStyle(
                            fontSize: 14,
                            color: msg.senderId == currentUserId
                                ? Colors.white
                                : pz.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _clubChatController,
                  decoration: const InputDecoration(hintText: 'Съобщение до клуба...'),
                  onSubmitted: (_) => _sendClubMessage(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: pz.accent,
                  foregroundColor: Colors.white,
                ),
                onPressed: _sendClubMessage,
                icon: const Icon(Icons.arrow_upward_rounded, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildClubAdminPanel(SpotClub club) {
    final pz = context.pz;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: pz.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: pz.hairline, width: 0.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Режим на достъп',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: pz.text,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'Open', label: Text('Свободен')),
                  ButtonSegment(
                    value: 'ApprovalRequired',
                    label: Text('С одобрение'),
                  ),
                ],
                selected: {club.accessMode},
                onSelectionChanged: (sel) => _changeAccessMode(sel.first),
              ),
              if (club.inviteCode != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'Код: ${club.inviteCode}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: pz.accent,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: club.inviteCode!),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Кодът е копиран.')),
                        );
                      },
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Копирай'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_pendingRequests.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: pz.card,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Няма чакащи заявки за одобрение.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: pz.textSecondary),
            ),
          )
        else
          for (final req in _pendingRequests)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: pz.card,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            req.fullName,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: pz.text,
                            ),
                          ),
                          Text(
                            '@${req.username} · ${SkillLevelInfo.label(req.skillLevel)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: pz.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: pz.red),
                      onPressed: () => _decideRequest(req, false),
                    ),
                    IconButton(
                      icon: Icon(Icons.check_circle, color: pz.green),
                      onPressed: () => _decideRequest(req, true),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildSessionsSection() {
    final pz = context.pz;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: () async {
            await showComposeSheet(
              context,
              attachSession: true,
              initialSpotId: widget.spot.id,
            );
            _loadSpotSessions();
          },
          icon: const Icon(Icons.add_rounded),
          label: const Text('+ Запиши сесия тук'),
        ),
        const SizedBox(height: 12),
        if (_isLoadingSessions)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_spotSessions.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: pz.card,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Все още няма записани сесии на този спот.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: pz.textSecondary),
            ),
          )
        else
          for (final s in _spotSessions)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: pz.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: pz.hairline, width: 0.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          s.userName.isNotEmpty ? s.userName : 'Кайт райдър',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: pz.text,
                          ),
                        ),
                        Text(
                          PwrDateUtils.shortDate(s.sessionDate),
                          style: TextStyle(fontSize: 12, color: pz.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${s.durationMinutes} мин · ${s.windSpeedKnots.round()} kts · ${s.kiteSize.round()} m² · ${s.boardTypeDisplay}'
                      '${s.maxJumpHeightMeters != null ? ' · WOO ${s.maxJumpHeightMeters!.toStringAsFixed(1)} m' : ''}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: windColor(s.windSpeedKnots, pz.brightness),
                      ),
                    ),
                    if (s.notes != null && s.notes!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        s.notes!,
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
    );
  }

  Widget _buildInfoSection() {
    final pz = context.pz;
    final spot = widget.spot;
    final v = _state.getVtmisForSpot(spot);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: pz.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: pz.hairline, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Описание',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: pz.text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            spot.description?.isNotEmpty == true
                ? spot.description!
                : 'Няма въведено описание.',
            style: TextStyle(
              fontSize: 14,
              height: 1.45,
              color: pz.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Водни спортове',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: pz.text,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: spot.sports
                .map(
                  (sp) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: pz.accentSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      sp,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: pz.accent,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 14),
          Divider(height: 0.5, color: pz.hairline),
          const SizedBox(height: 12),
          _InfoLine(label: 'Държава', value: spot.country),
          if (spot.region != null) _InfoLine(label: 'Регион', value: spot.region!),
          _InfoLine(label: 'Тип вода', value: spot.waterTypeDisplay),
          _InfoLine(
            label: 'Посока на вятъра',
            value: spot.bestWindDirections ?? '-',
          ),
          if (spot.latitude != null && spot.longitude != null)
            _InfoLine(
              label: 'Координати',
              value:
                  '${spot.latitude!.toStringAsFixed(2)}° N, ${spot.longitude!.toStringAsFixed(2)}° E',
            ),
          if (v != null)
            _InfoLine(
              label: 'Жива VTMIS станция',
              value:
                  '${v.station} (${v.kts.toStringAsFixed(1)} kts ${v.direction})',
            ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _InfoLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: pz.textSecondary)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: pz.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
