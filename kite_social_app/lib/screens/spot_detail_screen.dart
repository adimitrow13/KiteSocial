import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/pwrzone_widgets.dart';
import 'register_club_screen.dart';

class SpotDetailScreen extends StatefulWidget {
  final Spot spot;

  const SpotDetailScreen({super.key, required this.spot});

  @override
  State<SpotDetailScreen> createState() => _SpotDetailScreenState();
}

class _SpotDetailScreenState extends State<SpotDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final AppState _state = AppState();

  SpotClub? _club;
  bool _isLoadingClub = true;
  bool _isJoining = false;

  List<ClubAnnouncement> _announcements = [];
  List<ChatMessage> _clubMessages = [];
  List<ClubMemberRequest> _pendingRequests = [];
  List<KiteSession> _spotSessions = [];
  bool _isLoadingSessions = true;

  int _clubSubTab = 0; // 0: Обяви, 1: Клубен чат, 2: Управление
  final _announcementController = TextEditingController();
  final _clubChatController = TextEditingController();
  Timer? _clubChatTimer;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadClub();
    _loadSpotSessions();
    _clubChatTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) {
        if (_club != null && _club!.isApprovedMember && _clubSubTab == 1) {
          _loadClubChat(_club!.id, silent: true);
        }
      },
    );
  }

  @override
  void dispose() {
    _clubChatTimer?.cancel();
    _tabController.dispose();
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  Future<void> _decideRequest(ClubMemberRequest req, bool approve) async {
    final club = _club;
    if (club == null) return;
    try {
      await ApiService().decideClubRequest(club.id, req.userId, approve: approve);
      await _loadClub();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        final hasAlert = _state.windAlertSpotIds.contains(widget.spot.id);
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.spot.name),
                Text(
                  '${widget.spot.country} • ${widget.spot.waterTypeDisplay}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: PwrZoneColors.textMuted,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: hasAlert
                    ? 'Изключи вятърно известие'
                    : 'Включи вятърно известие',
                icon: Icon(
                  hasAlert
                      ? Icons.notifications_active
                      : Icons.notifications_none,
                  color: hasAlert
                      ? PwrZoneColors.clubGold
                      : PwrZoneColors.textSecondary,
                ),
                onPressed: _toggleWindAlert,
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Клуб'),
                Tab(text: 'Сесии'),
                Tab(text: 'Инфо'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildClubTab(),
              _buildSessionsTab(),
              _buildInfoTab(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildClubTab() {
    if (_isLoadingClub) {
      return const Center(child: CircularProgressIndicator());
    }

    final club = _club;
    if (club == null) {
      return EmptyStateView(
        icon: Icons.verified_outlined,
        title: 'Няма регистриран официален клуб',
        subtitle:
            'Ако управлявате локален кайт клуб или училище на ${widget.spot.name}, можете да го регистрирате тук.',
        action: ElevatedButton.icon(
          onPressed: () async {
            final created = await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (_) => RegisterClubScreen(spot: widget.spot),
              ),
            );
            if (created == true) {
              _loadClub();
            }
          },
          icon: const Icon(Icons.add_business_outlined),
          label: const Text('Регистрирай официален клуб'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadClub,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          // Verified Club header card
          PwrCard(
            borderColor: PwrZoneColors.verifiedEmerald.withValues(alpha: 0.45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: PwrZoneColors.verifiedEmerald.withValues(
                          alpha: 0.16,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.verified,
                        color: PwrZoneColors.verifiedEmerald,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            club.name,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${club.membersCount} члена • ${club.isOpenAccess ? 'Отворен достъп' : 'С одобрение от админ'}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: PwrZoneColors.textMuted,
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
                    style: const TextStyle(
                      fontSize: 13,
                      color: PwrZoneColors.textSecondary,
                    ),
                  ),
                ],
                if (club.contactInfo != null &&
                    club.contactInfo!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.contact_mail_outlined,
                        size: 15,
                        color: PwrZoneColors.primaryCyan,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          club.contactInfo!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: PwrZoneColors.primaryCyan,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                if (!club.isApprovedMember)
                  SizedBox(
                    width: double.infinity,
                    child: club.isPendingMember
                        ? OutlinedButton.icon(
                            onPressed: null,
                            icon: const Icon(Icons.hourglass_top),
                            label: const Text('Заявката очаква одобрение'),
                          )
                        : ElevatedButton.icon(
                            onPressed: _isJoining ? null : _joinClub,
                            icon: const Icon(Icons.group_add_outlined),
                            label: const Text('Заяви членство'),
                          ),
                  )
                else
                  VerifiedClubBadge(
                    label: club.isAdmin
                        ? 'Вие сте администратор на клуба'
                        : 'Одобрен член на клуба',
                    color: club.isAdmin
                        ? PwrZoneColors.clubGold
                        : PwrZoneColors.verifiedEmerald,
                    icon: club.isAdmin ? Icons.star_outline : Icons.check_circle,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Sub-tabs: Обяви, Клубен чат, Управление (Admin)
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text('Обяви (${_announcements.length})'),
                selected: _clubSubTab == 0,
                onSelected: (_) => setState(() => _clubSubTab = 0),
              ),
              ChoiceChip(
                label: const Text('Клубен чат'),
                selected: _clubSubTab == 1,
                onSelected: (_) {
                  setState(() => _clubSubTab = 1);
                  if (club.isApprovedMember) _loadClubChat(club.id);
                },
              ),
              if (club.isAdmin)
                ChoiceChip(
                  label: Text('Управление (${_pendingRequests.length})'),
                  selected: _clubSubTab == 2,
                  onSelected: (_) {
                    setState(() => _clubSubTab = 2);
                    _loadRequests(club.id);
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),

          if (_clubSubTab == 0) _buildAnnouncementsSection(club),
          if (_clubSubTab == 1) _buildClubChatSection(club),
          if (_clubSubTab == 2 && club.isAdmin) _buildManageSection(club),
        ],
      ),
    );
  }

  Widget _buildAnnouncementsSection(SpotClub club) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (club.isAdmin) ...[
          PwrCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _announcementController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Нова официална обява за клуба...',
                    prefixIcon: Icon(Icons.campaign_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    onPressed: _postAnnouncement,
                    icon: const Icon(Icons.send, size: 16),
                    label: const Text('Публикувай обява'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (_announcements.isEmpty)
          const PwrCard(
            child: Text(
              'Няма публикувани обяви в този клуб.',
              style: TextStyle(color: PwrZoneColors.textMuted),
            ),
          )
        else
          ..._announcements.map(
            (a) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PwrCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.campaign_outlined,
                          size: 16,
                          color: PwrZoneColors.clubGold,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            a.authorName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Text(
                          PwrDateUtils.relativeTime(a.createdAtUtc),
                          style: const TextStyle(
                            fontSize: 11,
                            color: PwrZoneColors.textSubtle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(a.content, style: const TextStyle(fontSize: 14)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildClubChatSection(SpotClub club) {
    if (!club.isApprovedMember) {
      return PwrCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(
              Icons.lock_outline,
              size: 40,
              color: PwrZoneColors.clubGold,
            ),
            const SizedBox(height: 10),
            const Text(
              'Клубният чат е заключен',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              'Само одобрени членове на клуба могат да четат и пишат тук.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: PwrZoneColors.textMuted),
            ),
            const SizedBox(height: 14),
            if (club.isPendingMember)
              const OutlinedButton(
                onPressed: null,
                child: Text('Заявката очаква одобрение'),
              )
            else
              ElevatedButton.icon(
                onPressed: _isJoining ? null : _joinClub,
                icon: const Icon(Icons.group_add_outlined),
                label: const Text('Заяви членство'),
              ),
          ],
        ),
      );
    }

    final currentUserId = _state.currentUser?.id;

    return PwrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                'Клубен чат',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.refresh, size: 18),
                onPressed: () => _loadClubChat(club.id),
              ),
            ],
          ),
          const Divider(),
          const SizedBox(height: 10),
          if (_clubMessages.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'Все още няма съобщения в клубния чат.',
                  style: TextStyle(color: PwrZoneColors.textMuted),
                ),
              ),
            )
          else
            ..._clubMessages.map((msg) {
              final isMe =
                  currentUserId != null && msg.senderId == currentUserId;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isMe
                        ? PwrZoneColors.oceanBlue.withValues(alpha: 0.25)
                        : PwrZoneColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            msg.senderName,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: PwrZoneColors.primaryCyan,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            PwrDateUtils.timeOnly(msg.createdAtUtc),
                            style: const TextStyle(
                              fontSize: 10,
                              color: PwrZoneColors.textSubtle,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(msg.content, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _clubChatController,
                  decoration: const InputDecoration(
                    hintText: 'Напиши съобщение до клуба...',
                  ),
                  onSubmitted: (_) => _sendClubMessage(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: PwrZoneColors.primaryCyan,
                  foregroundColor: PwrZoneColors.scaffoldBg,
                ),
                onPressed: _sendClubMessage,
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildManageSection(SpotClub club) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (club.inviteCode != null && club.inviteCode!.isNotEmpty)
          PwrCard(
            child: Row(
              children: [
                const Icon(Icons.vpn_key_outlined, color: PwrZoneColors.clubGold),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Код за покана',
                        style: TextStyle(
                          fontSize: 12,
                          color: PwrZoneColors.textMuted,
                        ),
                      ),
                      Text(
                        club.inviteCode!,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                          color: PwrZoneColors.clubGold,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: club.inviteCode!));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Кодът е копиран.')),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Копирай'),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        PwrCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Режим на членство',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Отворен (Open)'),
                    selected: club.isOpenAccess,
                    onSelected: (_) => _changeAccessMode('Open'),
                  ),
                  ChoiceChip(
                    label: const Text('С одобрение (Approval)'),
                    selected: !club.isOpenAccess,
                    onSelected: (_) => _changeAccessMode('ApprovalRequired'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        PwrCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Чакащи заявки за членство',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (_pendingRequests.isEmpty)
                const Text(
                  'Няма чакащи заявки.',
                  style: TextStyle(color: PwrZoneColors.textMuted),
                )
              else
                ..._pendingRequests.map(
                  (req) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        UserAvatar(
                          avatarUrl: req.avatarUrl,
                          fallbackName: req.fullName,
                          radius: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                req.fullName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '@${req.username} • ${SkillLevelInfo.label(req.skillLevel)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: PwrZoneColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Одобри',
                          icon: const Icon(
                            Icons.check_circle,
                            color: PwrZoneColors.verifiedEmerald,
                          ),
                          onPressed: () => _decideRequest(req, true),
                        ),
                        IconButton(
                          tooltip: 'Откажи',
                          icon: const Icon(
                            Icons.cancel,
                            color: PwrZoneColors.errorRose,
                          ),
                          onPressed: () => _decideRequest(req, false),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSessionsTab() {
    if (_isLoadingSessions) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_spotSessions.isEmpty) {
      return const EmptyStateView(
        icon: Icons.kitesurfing,
        title: 'Все още няма записани сесии тук',
        subtitle: 'Запишете първата сесия за този спот от таб "Сесия".',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: _spotSessions.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final s = _spotSessions[index];
        return PwrCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UserAvatar(
                    avatarUrl: s.userAvatarUrl,
                    fallbackName: s.userName,
                    radius: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.userName.isNotEmpty ? s.userName : 'Райдър',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    PwrDateUtils.shortDate(s.sessionDate),
                    style: const TextStyle(
                      fontSize: 12,
                      color: PwrZoneColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  VerifiedClubBadge(
                    label: s.boardTypeDisplay,
                    color: PwrZoneColors.primaryCyan,
                    icon: Icons.surfing,
                  ),
                  VerifiedClubBadge(
                    label: '${s.windSpeedKnots.toStringAsFixed(0)} kn',
                    color: PwrZoneColors.oceanBlue,
                    icon: Icons.air,
                  ),
                  VerifiedClubBadge(
                    label: '${s.kiteSize.toStringAsFixed(0)} m2',
                    color: PwrZoneColors.textSecondary,
                    icon: Icons.paragliding,
                  ),
                  if (s.maxJumpHeightMeters != null)
                    VerifiedClubBadge(
                      label: 'WOO ${s.maxJumpHeightMeters!.toStringAsFixed(1)}m',
                      color: PwrZoneColors.clubGold,
                      icon: Icons.height,
                    ),
                ],
              ),
              if (s.notes != null && s.notes!.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  s.notes!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: PwrZoneColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoTab() {
    final s = widget.spot;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (s.imageUrl != null && s.imageUrl!.trim().isNotEmpty) ...[
          PwrMediaPreview(url: s.imageUrl!, height: 200),
          const SizedBox(height: 12),
        ],
        PwrCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Характеристики на спота',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              _infoRow('Държава', s.country),
              if (s.region != null && s.region!.isNotEmpty)
                _infoRow('Регион', s.region!),
              _infoRow('Тип вода', s.waterTypeDisplay),
              if (s.bestWindDirections != null &&
                  s.bestWindDirections!.isNotEmpty)
                _infoRow('Най-добър вятър', s.bestWindDirections!),
              if (s.latitude != null && s.longitude != null)
                _infoRow(
                  'Координати',
                  '${s.latitude!.toStringAsFixed(4)}, ${s.longitude!.toStringAsFixed(4)}',
                ),
              _infoRow('Записани сесии', '${s.sessionsCount}'),
            ],
          ),
        ),
        if (s.description != null && s.description!.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          PwrCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Описание',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  s.description!,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: PwrZoneColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: PwrZoneColors.textMuted,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
