import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../utils/wind_math.dart';
import '../widgets/apple_widgets.dart';
import 'add_spot_screen.dart';
import 'country_chat_screen.dart';
import 'spot_detail_screen.dart';

class SpotsTab extends StatefulWidget {
  const SpotsTab({super.key});

  @override
  State<SpotsTab> createState() => _SpotsTabState();
}

class _SpotsTabState extends State<SpotsTab> {
  final AppState _state = AppState();
  final _searchController = TextEditingController();

  static const List<String> _countries = [
    'България',
    'Гърция',
    'Турция',
    'Всички',
  ];

  static const List<String> _sports = [
    'Всички',
    'Кайт',
    'Уиндсърф',
    'Уингфойл',
    'Сърф',
    'Уейк',
    'SUP / Каяк',
  ];

  @override
  void initState() {
    super.initState();
    _searchController.text = _state.spotSearchQuery;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesFilters(Spot s) {
    final matchesSport =
        _state.spotSportFilter == 'Всички' ||
        s.sports.contains(_state.spotSportFilter);
    final matchesCountry =
        _state.spotCountryFilter == 'Всички' ||
        s.country == _state.spotCountryFilter;
    return matchesSport && matchesCountry;
  }

  String _distanceLabelForSpot(Spot s) {
    final user = _state.currentUser;
    if (user == null || s.latitude == null || s.longitude == null) return '';
    final km = WindMath.haversineKm(
      user.locationLat,
      user.locationLon,
      s.latitude!,
      s.longitude!,
    );
    return WindMath.formatDistanceLabel(km, s.country);
  }

  void _openSpot(Spot spot, {int initialTab = 0}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SpotDetailScreen(spot: spot, initialTab: initialTab),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;

    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        final activeCountry = _state.spotCountryFilter == 'Всички'
            ? 'България'
            : _state.spotCountryFilter;
        final query = _state.spotSearchQuery.trim().toLowerCase();

        final filtered = _state.spots.where((s) {
          if (!_matchesFilters(s)) return false;
          if (query.isEmpty) return true;
          return s.name.toLowerCase().contains(query) ||
              s.shortName.toLowerCase().contains(query) ||
              (s.region?.toLowerCase().contains(query) ?? false);
        }).toList();

        return SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              await _state.refreshVtmisStations();
              await _state.loadSpots();
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                // Apple Large Title + Inline Country Selector + Add (+)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        'Спотове',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.6,
                          color: pz.text,
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                      initialValue: _state.spotCountryFilter,
                      onSelected: (c) => _state.loadSpots(country: c),
                      itemBuilder: (ctx) => _countries
                          .map((c) => PopupMenuItem(value: c, child: Text(c)))
                          .toList(),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 15,
                              color: pz.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _state.spotCountryFilter,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: pz.accent,
                              ),
                            ),
                            Icon(
                              Icons.arrow_drop_down_rounded,
                              color: pz.accent,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: InkWell(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AddSpotScreen(),
                          ),
                        ),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: pz.accentSoft,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.add_rounded,
                            size: 18,
                            color: pz.accent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Search Bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: pz.segBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: pz.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: (q) => _state.loadSpots(search: q),
                          decoration: InputDecoration(
                            hintText: 'Търсене на спот или регион',
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 10,
                            ),
                            hintStyle: TextStyle(
                              fontSize: 14,
                              color: pz.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      if (_searchController.text.isNotEmpty)
                        IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: pz.textSecondary,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            _state.loadSpots(search: '');
                          },
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Sport Filter Pills
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _sports.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (context, idx) {
                      final sp = _sports[idx];
                      final selected = _state.spotSportFilter == sp;
                      return GestureDetector(
                        onTap: () => _state.setSportFilter(sp),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? pz.accent : pz.card,
                            borderRadius: BorderRadius.circular(999),
                            border: selected
                                ? null
                                : Border.all(color: pz.hairline, width: 0.5),
                          ),
                          child: Text(
                            sp,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color:
                                  selected ? Colors.white : pz.textSecondary,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),

                _buildBestToday(),
                const SizedBox(height: 16),
                _buildCompareTable(),
                const SizedBox(height: 16),

                // All Locations Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'ВСИЧКИ ЛОКАЦИИ (${filtered.length})',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: pz.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                if (_state.isLoadingSpots && filtered.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (filtered.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: pz.card,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Няма спотове за този филтър.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: pz.textSecondary),
                    ),
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      color: pz.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: pz.hairline, width: 0.5),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: List.generate(filtered.length, (idx) {
                        final s = filtered[idx];
                        final w = _state.getCurrentWind(s);
                        final off = _state.isSpotOffshore(s) == true;
                        final fav = _state.favoriteSpotIds.contains(s.id);
                        final col = w != null
                            ? (off
                                ? pz.red
                                : windColor(w.kts, pz.brightness))
                            : pz.textMuted;
                        final dist = _distanceLabelForSpot(s);
                        final club = _state.clubsBySpotId[s.id];

                        return Column(
                          children: [
                            if (idx > 0)
                              Padding(
                                padding: const EdgeInsets.only(left: 16),
                                child: Divider(
                                  height: 0.5,
                                  color: pz.hairline,
                                ),
                              ),
                            Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () => _openSpot(s),
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        12,
                                        8,
                                        12,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        s.name,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 15,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: pz.text,
                                                        ),
                                                      ),
                                                    ),
                                                    if (club != null) ...[
                                                      const SizedBox(width: 6),
                                                      const RoleBadge(
                                                        badgeType: 'club',
                                                        size: 14,
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  '${dist.isNotEmpty ? dist : (s.region ?? s.country)} · ${s.sports.take(2).join(', ')}',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: pz.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              if (w != null) ...[
                                                Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    WindDirectionArrow(
                                                      flowDeg: w.deg,
                                                      color: col,
                                                      size: 13,
                                                    ),
                                                    const SizedBox(width: 3),
                                                    Text(
                                                      '${w.kts.round()}',
                                                      style: TextStyle(
                                                        fontSize: 15,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: col,
                                                      ),
                                                    ),
                                                    Text(
                                                      ' kts',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: col,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                if (off)
                                                  Text(
                                                    'ОФШОР',
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: pz.red,
                                                    ),
                                                  )
                                                else if (w.live)
                                                  Text(
                                                    'на живо',
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: pz.green,
                                                    ),
                                                  ),
                                              ] else
                                                ConstrainedBox(
                                                  constraints:
                                                      const BoxConstraints(
                                                    maxWidth: 96,
                                                  ),
                                                  child: Text(
                                                    s.liveWind ??
                                                        s.waterTypeDisplay,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: pz.textMuted,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Любим спот',
                                  onPressed: () {
                                    _state.toggleFavoriteSpot(s.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          fav
                                              ? 'Премахнат от любими'
                                              : 'Добавен в любими',
                                        ),
                                      ),
                                    );
                                  },
                                  icon: Icon(
                                    fav
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                    color: fav ? pz.gold : pz.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                const SizedBox(height: 16),

                // National Community Chat Card
                InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CountryChatScreen(country: activeCountry),
                    ),
                  ),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: pz.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: pz.hairline, width: 0.5),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Общност: $activeCountry',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: pz.text,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Национален чат · активна общност',
                              style: TextStyle(
                                fontSize: 12,
                                color: pz.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: pz.textMuted,
                        ),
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

  Widget _buildBestToday() {
    final pz = context.pz;
    final quiver = _state.currentUser?.kites ?? const [9, 12];
    final pool = _state.spots.where(_matchesFilters).toList();

    final ranked = <({Spot spot, KiteFitResult fit})>[];
    final avoid = <({Spot spot, String dir})>[];

    for (final s in pool) {
      final fit = _state.computeSpotKiteFit(s);
      if (fit != null && fit.score > 0) {
        ranked.add((spot: s, fit: fit));
      }
      if (_state.isSpotOffshore(s) == true) {
        final w = _state.getCurrentWind(s);
        if (w != null) {
          avoid.add((spot: s, dir: w.dir));
        }
      }
    }

    ranked.sort((a, b) {
      final scoreCmp = b.fit.score.compareTo(a.fit.score);
      if (scoreCmp != 0) return scoreCmp;
      return b.spot.onWater.compareTo(a.spot.onWater);
    });
    final top3 = ranked.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'НАЙ-ДОБРЕ ДНЕС',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                  color: pz.textSecondary,
                ),
              ),
              Text(
                'за крила ${quiver.join(' и ')} m²',
                style: TextStyle(fontSize: 11, color: pz.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: pz.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: pz.hairline, width: 0.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: top3.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: Text(
                      'Днес няма спот с подходящ вятър за този филтър.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: pz.textSecondary),
                    ),
                  ),
                )
              : Column(
                  children: List.generate(top3.length, (i) {
                    final item = top3[i];
                    final col = windColor(item.fit.kts, pz.brightness);
                    final dist = _distanceLabelForSpot(item.spot);
                    return Column(
                      children: [
                        if (i > 0)
                          Padding(
                            padding: const EdgeInsets.only(left: 56),
                            child: Divider(height: 0.5, color: pz.hairline),
                          ),
                        InkWell(
                          onTap: () => _openSpot(item.spot, initialTab: 0),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: windSoftBg(
                                      item.fit.kts,
                                      pz.brightness,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '${i + 1}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: col,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.spot.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: pz.text,
                                        ),
                                      ),
                                      Text(
                                        '${item.fit.pickKite}-ката ти · ${item.spot.onWater} на вода${dist.isNotEmpty ? ' · $dist' : ''}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: pz.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        WindDirectionArrow(
                                          flowDeg: item.fit.deg,
                                          color: col,
                                          size: 14,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          '${item.fit.kts.round()}',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                            color: col,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      item.fit.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: col,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
        ),
        if (avoid.isNotEmpty) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, size: 15, color: pz.red),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Избягвай днес: ${avoid.map((x) => '${x.spot.shortName} (${x.dir} — извън посоките на спота)').join(', ')}',
                    style: TextStyle(fontSize: 12, color: pz.red),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCompareTable() {
    final pz = context.pz;
    final favs = _state.favoriteSpotIds
        .map((id) => _state.spots.where((s) => s.id == id).firstOrNull)
        .whereType<Spot>()
        .toList();

    if (favs.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: pz.card,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          'Добави спотове със звездичка, за да ги сравняваш тук.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: pz.textSecondary),
        ),
      );
    }

    final firstForecast = _state.getForecastForSpot(favs.first);
    final days = firstForecast.days;
    if (days.isEmpty) return const SizedBox.shrink();
    final di = _state.compareDayIdx.clamp(0, days.length - 1);
    final hours = days[di].slots.map((s) => s.hourLabel).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'ЛЮБИМИ · ПРОГНОЗА',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                  color: pz.textSecondary,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: pz.segBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(days.length, (i) {
                    final sel = i == di;
                    return GestureDetector(
                      onTap: () => _state.setCompareDay(i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: sel ? pz.segPill : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          days[i].label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: sel ? pz.text : pz.textSecondary,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: pz.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: pz.hairline, width: 0.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header row
              Row(
                children: [
                  SizedBox(
                    width: 74,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text(
                        'Спот',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: pz.textMuted,
                        ),
                      ),
                    ),
                  ),
                  for (final h in hours)
                    Expanded(
                      child: Text(
                        h,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: pz.textMuted,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              // Rows per favorite spot
              for (final s in favs) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 74,
                        child: GestureDetector(
                          onTap: () => _openSpot(s, initialTab: 0),
                          child: Padding(
                            padding: const EdgeInsets.only(left: 4, right: 4),
                            child: Text(
                              s.shortName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: pz.text,
                              ),
                            ),
                          ),
                        ),
                      ),
                      for (final sl in _state.getForecastForSpot(s).days[di].slots)
                        Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 1.5),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              color: windSoftBg(
                                sl.kts.toDouble(),
                                pz.brightness,
                              ),
                              borderRadius: BorderRadius.circular(8),
                              border: WindMath.isDirAllowed(
                                        s.bestWindDirections ?? '',
                                        sl.dir,
                                      ) ==
                                      false
                                  ? Border.all(color: pz.red, width: 1.5)
                                  : null,
                            ),
                            child: Column(
                              children: [
                                Text(
                                  '${sl.kts}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    height: 1.0,
                                    color: windColor(
                                      sl.kts.toDouble(),
                                      pz.brightness,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                WindDirectionArrow(
                                  flowDeg: sl.flowDeg,
                                  color: WindMath.isDirAllowed(
                                            s.bestWindDirections ?? '',
                                            sl.dir,
                                          ) ==
                                          false
                                      ? pz.red
                                      : windColor(
                                          sl.kts.toDouble(),
                                          pz.brightness,
                                        ),
                                  size: 11,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const WindScaleLegend(),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          border: Border.all(color: pz.red, width: 1.5),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'неподходяща посока',
                        style: TextStyle(fontSize: 10, color: pz.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
