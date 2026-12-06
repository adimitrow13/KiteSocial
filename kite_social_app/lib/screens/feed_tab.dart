import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../utils/wind_math.dart';
import '../widgets/apple_widgets.dart';
import '../widgets/compose_sheet.dart';
import '../widgets/pwrzone_widgets.dart';
import 'comments_screen.dart';
import 'listing_detail_screen.dart';
import 'notifications_screen.dart';
import 'public_profile_screen.dart';
import 'spot_detail_screen.dart';

class FeedTab extends StatefulWidget {
  const FeedTab({super.key});

  @override
  State<FeedTab> createState() => _FeedTabState();
}

class _FeedTabState extends State<FeedTab> {
  final AppState _state = AppState();
  final ScrollController _scrollController = ScrollController();
  bool _collapsedHeader = false;

  static const List<({String key, String label})> _segTabs = [
    (key: 'all', label: 'За теб'),
    (key: 'spots', label: 'Моите спотове'),
    (key: 'following', label: 'Следвани'),
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final next = _scrollController.hasClients && _scrollController.offset > 24;
    if (next != _collapsedHeader) {
      setState(() => _collapsedHeader = next);
    }
  }

  Spot? _resolveHomeSpot() {
    if (_state.spots.isEmpty) return null;
    final homeId = _state.currentUser?.homeSpotId;
    if (homeId != null) {
      final hit = _state.spots.where((s) => s.id == homeId).firstOrNull;
      if (hit != null) return hit;
    }
    return _state.spots.first;
  }

  String _compactHeaderTitle(Spot? home) {
    if (home == null) return 'Фийд';
    final w = _state.getCurrentWind(home);
    if (w == null) return 'Фийд';
    return '${home.shortName} · ${w.kts.round()} kts ${w.dir}';
  }

  void _openSpot(Spot spot, {int initialTab = 0}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SpotDetailScreen(spot: spot, initialTab: initialTab),
      ),
    );
  }

  void _openSpotById(String spotId, {int initialTab = 0}) {
    final sp = _state.spots.where((s) => s.id == spotId).firstOrNull;
    if (sp != null) _openSpot(sp, initialTab: initialTab);
  }

  void _openQuoteTarget(PostQuote quote) {
    if (quote.kind == 'listing') {
      final item = _state.listings
          .where((l) => l.id == quote.refId)
          .firstOrNull ??
          _state.listings.firstOrNull;
      if (item != null) {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: item)),
        );
      }
      return;
    }
    if (quote.kind == 'announcement') {
      _openSpotById(quote.refId, initialTab: 1);
      return;
    }
    final targetPost = _state.feedPosts
        .where((p) => p.id == quote.refId)
        .firstOrNull;
    if (targetPost != null) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => CommentsScreen(post: targetPost)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;

    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        final homeSpot = _resolveHomeSpot();
        final pinned = _state.feedPosts
            .where(
              (p) =>
                  p.kind == 'safety' && !_state.dismissedPinIds.contains(p.id),
            )
            .firstOrNull;

        final filteredPosts = _state.feedPosts
            .where((p) => pinned == null || p.id != pinned.id)
            .toList();

        final activeSegIdx = _segTabs
            .indexWhere((t) => t.key == _state.feedScope)
            .clamp(0, _segTabs.length - 1);

        final unreadCount = _state.unreadNotificationsCount;

        return SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Collapsing Apple Frosted Header
              FrostedBar(
                backgroundColor: pz.glassBg,
                border: Border(
                  bottom: BorderSide(color: pz.hairline, width: 0.5),
                ),
                padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 160),
                        opacity: _collapsedHeader ? 1.0 : 0.0,
                        child: Text(
                          _compactHeaderTitle(homeSpot),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: pz.text,
                          ),
                        ),
                      ),
                    ),
                    // Compose (+) Pill
                    InkWell(
                      onTap: () => showComposeSheet(context),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: pz.accentSoft,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.add_rounded,
                          size: 20,
                          color: pz.accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Notifications bell
                    InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const NotificationsScreen(),
                        ),
                      ),
                      borderRadius: BorderRadius.circular(999),
                      child: SizedBox(
                        width: 34,
                        height: 34,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            Icon(
                              Icons.notifications_none_rounded,
                              size: 22,
                              color: pz.text,
                            ),
                            if (unreadCount > 0)
                              Positioned(
                                right: 2,
                                top: 2,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: pz.red,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 15,
                                  ),
                                  child: Text(
                                    unreadCount > 9 ? '9+' : '$unreadCount',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    await _state.refreshVtmisStations();
                    await _state.loadFeed();
                  },
                  child: ListView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    children: [
                      Text(
                        'Фийд',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.6,
                          color: pz.text,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (homeSpot != null) ...[
                        _buildConditionsHero(homeSpot),
                        const SizedBox(height: 16),
                      ],
                      _buildOnWaterStrip(),
                      if (pinned != null) ...[
                        const SizedBox(height: 14),
                        _buildPinnedSafetyBanner(pinned),
                      ],
                      const SizedBox(height: 14),
                      AppleSegmentedControl(
                        options: _segTabs.map((t) => t.label).toList(),
                        activeIndex: activeSegIdx,
                        onChanged: (idx) =>
                            _state.loadFeed(scope: _segTabs[idx].key),
                      ),
                      const SizedBox(height: 14),
                      if (_state.isLoadingFeed && filteredPosts.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (filteredPosts.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: pz.card,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _state.feedScope == 'spots'
                                ? 'Няма публикации от любимите ти спотове. Добави спотове със звездичка.'
                                : 'Няма публикации в този филтър.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: pz.textSecondary,
                            ),
                          ),
                        )
                      else
                        for (final post in filteredPosts) ...[
                          _buildPostCard(post),
                          const SizedBox(height: 14),
                        ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildConditionsHero(Spot spot) {
    final pz = context.pz;
    final w = _state.getCurrentWind(spot);
    if (w == null) return const SizedBox.shrink();

    final v = _state.getVtmisForSpot(spot);
    final fit = _state.computeSpotKiteFit(spot);
    final off = _state.isSpotOffshore(spot) == true;
    final col = windColor(w.kts, pz.brightness);
    final forecast = _state.getForecastForSpot(spot);
    final slots = forecast.days.isNotEmpty ? forecast.days.first.slots : const <HourlyWindSlot>[];

    final nowHour = DateTime.now().hour;
    var curIdx = -1;
    for (var i = 0; i < slots.length; i++) {
      final h = int.tryParse(slots[i].hourLabel.replaceAll(RegExp(r'[^0-9]'), ''));
      if (h != null && h <= nowHour && nowHour < h + 2) {
        curIdx = i;
      }
    }
    final maxK = slots.fold<int>(
      30,
      (prev, s) => s.kts > prev ? s.kts : prev,
    );

    return GestureDetector(
      onTap: () => _openSpot(spot),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: pz.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: pz.hairline, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    spot.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: pz.text,
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (v != null) ...[
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: pz.green,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'VTMIS · ${v.updatedAt}',
                        style: TextStyle(fontSize: 12, color: pz.textSecondary),
                      ),
                    ] else
                      Text(
                        'Прогноза',
                        style: TextStyle(fontSize: 12, color: pz.textSecondary),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${w.kts.round()}',
                      style: TextStyle(
                        fontSize: 52,
                        fontWeight: FontWeight.w700,
                        height: 0.9,
                        letterSpacing: -1,
                        color: col,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              WindDirectionArrow(
                                flowDeg: w.deg,
                                color: col,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'kts ${w.dir}',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: pz.text,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            v != null
                                ? 'пориви ${v.gustKts.round()} kts'
                                : spot.waterTypeDisplay,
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
                if (fit != null && fit.score > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: windSoftBg(w.kts, pz.brightness),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Вземи',
                          style: TextStyle(
                            fontSize: 11,
                            color: pz.textSecondary,
                          ),
                        ),
                        Text(
                          '${fit.pickKite}-ката',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                            color: pz.text,
                          ),
                        ),
                        Text(
                          fit.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: col,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            if (slots.isNotEmpty) ...[
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(slots.length, (i) {
                  final s = slots[i];
                  final sCol = windColor(s.kts.toDouble(), pz.brightness);
                  final isNow = i == curIdx;
                  final ratio = (s.kts / maxK).clamp(0.14, 1.0);
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        children: [
                          Text(
                            '${s.kts}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: sCol,
                            ),
                          ),
                          const SizedBox(height: 4),
                          SizedBox(
                            height: 32,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                height: 32 * ratio,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: sCol.withValues(
                                    alpha: curIdx == -1 || isNow ? 1.0 : 0.45,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isNow ? 'Сега' : s.hourLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight:
                                  isNow ? FontWeight.w700 : FontWeight.w500,
                              color: isNow ? pz.text : pz.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ],
            if (off) ...[
              const SizedBox(height: 12),
              OffshoreWarningBanner(
                currentDir: w.dir,
                allowedDirs: WindMath.parseAllowedDirs(
                  spot.bestWindDirections ?? '',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOnWaterStrip() {
    final pz = context.pz;
    final activeSpots = _state.spots
        .where((s) => s.onWater > 0)
        .toList()
      ..sort((a, b) => b.onWater.compareTo(a.onWater));
    final topSpots = activeSpots.take(8).toList();
    if (topSpots.isEmpty) return const SizedBox.shrink();

    final totalRiders = _state.spots.fold<int>(0, (sum, s) => sum + s.onWater);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'СЕГА НА ВОДА',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                  color: pz.textSecondary,
                ),
              ),
              Text(
                '$totalRiders души общо',
                style: TextStyle(fontSize: 11, color: pz.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 78,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: topSpots.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final s = topSpots[index];
              final w = _state.getCurrentWind(s);
              final col = w != null
                  ? windColor(w.kts, pz.brightness)
                  : pz.textMuted;

              return GestureDetector(
                onTap: () => _openSpot(s),
                child: SizedBox(
                  width: 62,
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          color: col,
                          shape: BoxShape.circle,
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: pz.card,
                            shape: BoxShape.circle,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '${s.onWater}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  height: 1.0,
                                  color: pz.text,
                                ),
                              ),
                              if (w != null)
                                Text(
                                  '${w.kts.round()} kts',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    color: col,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.shortName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: pz.text,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPinnedSafetyBanner(Post pinned) {
    final pz = context.pz;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pz.goldSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: pz.gold,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.support_rounded,
              size: 18,
              color: Colors.black,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => CommentsScreen(post: pinned)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pinned.expires != null
                        ? 'Важно от клуба · до ${pinned.expires} ч.'
                        : 'Важно от клуба',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: pz.gold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    pinned.content,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: pz.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${pinned.displayAuthor} · ${pinned.commentsCount} отговора',
                    style: TextStyle(fontSize: 11, color: pz.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Скрий обявата',
            onPressed: () {
              _state.dismissPin(pinned.id);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Скрито до края на деня')),
              );
            },
            icon: Icon(Icons.close_rounded, size: 18, color: pz.textSecondary),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          ),
        ],
      ),
    );
  }

  Widget _buildPostCard(Post post) {
    final pz = context.pz;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: pz.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: pz.hairline, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Author header
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PublicProfileScreen(userId: post.userId),
                  ),
                ),
                child: RoleAvatar(
                  initials: post.authorInitials,
                  badgeType: post.badgeType,
                  size: 36,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              PublicProfileScreen(userId: post.userId),
                        ),
                      ),
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              post.displayAuthor,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: pz.text,
                              ),
                            ),
                          ),
                          if (post.badgeType != 'none') ...[
                            const SizedBox(width: 5),
                            RoleBadge(badgeType: post.badgeType),
                          ],
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        if (post.spotId != null && post.spotName != null) ...[
                          GestureDetector(
                            onTap: () => _openSpotById(post.spotId!),
                            child: Text(
                              post.spotName!,
                              style: TextStyle(fontSize: 12, color: pz.accent),
                            ),
                          ),
                          Text(
                            ' · ',
                            style: TextStyle(
                              fontSize: 12,
                              color: pz.textSecondary,
                            ),
                          ),
                        ],
                        Text(
                          PwrDateUtils.relativeTime(post.createdAtUtc),
                          style: TextStyle(
                            fontSize: 12,
                            color: pz.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Body + optional telemetry/report/media (taps open Connected Thread)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => CommentsScreen(post: post)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  post.content,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: pz.text,
                  ),
                ),
                if (post.report != null) ...[
                  const SizedBox(height: 10),
                  _buildReportBlock(post.report!),
                ],
                if (post.sessionSummary != null) ...[
                  const SizedBox(height: 10),
                  _buildSessionBlock(post.sessionSummary!),
                ],
                if (post.primaryMediaUrl != null ||
                    post.mediaCaption != null) ...[
                  const SizedBox(height: 10),
                  _buildMediaBlock(post),
                ],
              ],
            ),
          ),
          if (post.quote != null) ...[
            const SizedBox(height: 10),
            _buildQuoteEmbed(post.quote!),
          ],
          const SizedBox(height: 12),
          // 4-action bar: Like, Reply, Quote, Save
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  _ActionCounterButton(
                    icon: post.isLikedByCurrentUser
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: post.isLikedByCurrentUser
                        ? pz.red
                        : pz.textSecondary,
                    count: post.likesCount,
                    tooltip: 'Харесай',
                    onTap: () => _state.toggleLike(post.id),
                  ),
                  const SizedBox(width: 18),
                  _ActionCounterButton(
                    icon: Icons.chat_bubble_outline_rounded,
                    color: pz.textSecondary,
                    count: post.commentsCount,
                    tooltip: 'Отговори',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CommentsScreen(post: post),
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  _ActionCounterButton(
                    icon: Icons.format_quote_rounded,
                    color: pz.textSecondary,
                    count: post.quotesCount,
                    tooltip: 'Цитирай',
                    onTap: () => showQuoteSheet(
                      context,
                      PostQuote(
                        kind: 'post',
                        refId: post.id,
                        author: post.displayAuthor,
                        badgeType: post.badgeType,
                        title:
                            '${post.spotName != null ? '${post.spotName} · ' : ''}${PwrDateUtils.relativeTime(post.createdAtUtc)}',
                        meta: post.content,
                      ),
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: () {
                  _state.toggleSavePost(post.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        post.isSavedByCurrentUser
                            ? 'Постът е запазен'
                            : 'Премахнат от запазени',
                      ),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    post.isSavedByCurrentUser
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 19,
                    color: post.isSavedByCurrentUser
                        ? pz.accent
                        : pz.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReportBlock(ConditionReport r) {
    final pz = context.pz;
    final stale = r.isStale;
    final col = stale
        ? pz.textSecondary
        : windColor(r.kts.toDouble(), pz.brightness);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Opacity(
          opacity: stale ? 0.6 : 1.0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: pz.bg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      '${r.kts}',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        height: 1.0,
                        color: col,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            WindDirectionArrow(
                              flowDeg: r.flowDeg,
                              color: col,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'kts ${r.dir}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: pz.text,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'вълна ${r.wave} м',
                          style: TextStyle(
                            fontSize: 12,
                            color: pz.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Доклад',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: pz.text,
                      ),
                    ),
                    Text(
                      WindMath.formatAgeMinutes(r.ageMin),
                      style: TextStyle(fontSize: 11, color: pz.textSecondary),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (stale) ...[
          const SizedBox(height: 6),
          Text(
            'Замерено ${WindMath.formatAgeMinutes(r.ageMin)} — условията може вече да са други.',
            style: TextStyle(fontSize: 11, color: pz.textMuted),
          ),
        ],
      ],
    );
  }

  Widget _buildSessionBlock(PostSessionSummary s) {
    final pz = context.pz;
    final col = s.windKnots != null
        ? windColor(s.windKnots!, pz.brightness)
        : pz.textMuted;

    Widget stat(String label, String value, {Color? valueColor}) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 10, color: pz.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: valueColor ?? pz.text,
            ),
          ),
        ],
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        color: pz.bg,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 6, color: col),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.bolt_rounded,
                            size: 14,
                            color: pz.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Сесия · ${s.boardLabel}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: pz.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: stat(
                              'Вятър',
                              s.windKnots != null
                                  ? '${s.windKnots!.round()} kts'
                                  : '—',
                              valueColor: s.windKnots != null ? col : null,
                            ),
                          ),
                          Expanded(
                            child: stat('Време', '${s.durationMinutes} мин'),
                          ),
                          Expanded(
                            child: stat('Крило', '${s.kiteSize.round()} m²'),
                          ),
                          Expanded(
                            child: stat(
                              'Скок',
                              s.jumpHeightMeters != null
                                  ? '${s.jumpHeightMeters!.toStringAsFixed(1)} m'
                                  : '—',
                              valueColor: s.jumpHeightMeters != null
                                  ? pz.gold
                                  : null,
                            ),
                          ),
                        ],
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

  Widget _buildMediaBlock(Post post) {
    final url = post.primaryMediaUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: 4 / 5,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (url != null)
              Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const _KitePhotoPlaceholder(),
              )
            else
              const _KitePhotoPlaceholder(),
            if (post.mediaCaption != null)
              Positioned(
                left: 12,
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    post.mediaCaption!,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 12,
              top: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Снимка 4:5',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuoteEmbed(PostQuote q) {
    final pz = context.pz;
    return GestureDetector(
      onTap: () => _openQuoteTarget(q),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: pz.bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  q.author,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: pz.text,
                  ),
                ),
                if (q.badgeType != 'none') ...[
                  const SizedBox(width: 5),
                  RoleBadge(badgeType: q.badgeType, size: 14),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(
              q.title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: q.kind == 'listing' ? pz.accent : pz.text,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              q.meta,
              style: TextStyle(fontSize: 12, color: pz.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionCounterButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final int count;
  final String tooltip;
  final VoidCallback onTap;

  const _ActionCounterButton({
    required this.icon,
    required this.color,
    required this.count,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            if (count > 0) ...[
              const SizedBox(width: 5),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _KitePhotoPlaceholder extends StatelessWidget {
  const _KitePhotoPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7FD3FF), Color(0xFF2A8BFF), Color(0xFF00315F)],
        ),
      ),
      child: CustomPaint(painter: _KiteScenePainter()),
    );
  }
}

class _KiteScenePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final kitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    final kitePath = Path()
      ..moveTo(w * 0.30, h * 0.26)
      ..quadraticBezierTo(w * 0.50, h * 0.14, w * 0.70, h * 0.26);
    canvas.drawPath(kitePath, kitePaint);

    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..strokeWidth = 0.9;
    canvas.drawLine(
      Offset(w * 0.30, h * 0.26),
      Offset(w * 0.52, h * 0.67),
      linePaint,
    );
    canvas.drawLine(
      Offset(w * 0.70, h * 0.26),
      Offset(w * 0.52, h * 0.67),
      linePaint,
    );
    canvas.drawCircle(
      Offset(w * 0.52, h * 0.68),
      4,
      Paint()..color = Colors.white,
    );

    final wave1 = Path()
      ..moveTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.25, h * 0.73, w * 0.50, h * 0.78)
      ..quadraticBezierTo(w * 0.75, h * 0.83, w, h * 0.78)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      wave1,
      Paint()..color = const Color(0xFF00284D).withValues(alpha: 0.55),
    );

    final wave2 = Path()
      ..moveTo(0, h * 0.86)
      ..quadraticBezierTo(w * 0.25, h * 0.81, w * 0.50, h * 0.86)
      ..quadraticBezierTo(w * 0.75, h * 0.91, w, h * 0.86)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      wave2,
      Paint()..color = const Color(0xFF001A33).withValues(alpha: 0.65),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
