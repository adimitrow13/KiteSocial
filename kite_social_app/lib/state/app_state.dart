import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/demo_store.dart';
import '../utils/wind_math.dart';

/// Reactive application state shared across all PWRZONE screens.
class AppState extends ChangeNotifier {
  static const String _themePrefKey = 'pz_theme_mode';
  static const String _favoritesPrefKey = 'pz_favorite_spots';
  static const Set<String> _defaultFavoriteIds = {
    's1',
    'bg_pomorie',
    's4',
    'bg_kavatsi',
  };

  static final AppState _instance = AppState._internal();
  factory AppState() => _instance;
  AppState._internal() {
    _api.onSessionExpired = _handleSessionExpired;
  }

  final ApiService _api = ApiService();

  ThemeMode themeMode = ThemeMode.dark;

  Future<void> setThemeMode(ThemeMode mode) async {
    if (themeMode == mode) return;
    themeMode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _themePrefKey,
        mode == ThemeMode.light ? 'light' : 'dark',
      );
    } catch (_) {}
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_themePrefKey);
      if (saved == 'light') {
        themeMode = ThemeMode.light;
      } else if (saved == 'dark') {
        themeMode = ThemeMode.dark;
      }
      final favs = prefs.getStringList(_favoritesPrefKey);
      if (favs != null) {
        favoriteSpotIds = favs.toSet();
      } else {
        favoriteSpotIds = Set<String>.from(_defaultFavoriteIds);
      }
    } catch (_) {}
  }

  User? get currentUser => _api.currentUser;
  bool get isAuthenticated => _api.isAuthenticated;
  bool get isDemoMode => _api.isDemoMode;

  List<Post> feedPosts = [];
  String feedScope = 'all'; // all | spots | following

  List<Spot> spots = [];
  String spotCountryFilter = 'България';
  String spotSportFilter = 'Всички';
  int? spotWaterTypeFilter;
  String spotSearchQuery = '';
  int compareDayIdx = 0;

  Set<String> favoriteSpotIds = Set<String>.from(_defaultFavoriteIds);
  final Set<String> dismissedPinIds = {};

  Map<String, VtmisStation> vtmisStations = {};
  final Map<String, SpotForecast> forecastsBySpotId = {};

  List<KiteSession> mySessions = [];
  SessionStats sessionStats = const SessionStats();

  List<MarketplaceListing> listings = [];
  String listingCategoryFilter = 'Всички';
  String listingConditionFilter = 'Всички';
  String listingSearchQuery = '';
  bool listingOnlySaved = false;

  List<SpotClub> myClubs = [];
  final Map<String, SpotClub?> clubsBySpotId = {};
  final Set<String> windAlertSpotIds = {};
  List<AppNotification> notifications = [];

  bool isLoadingFeed = false;
  bool isLoadingSpots = false;
  bool isLoadingSessions = false;
  bool isLoadingMarket = false;
  bool isLoadingNotifications = false;
  String? feedError;
  String? spotsError;
  String? marketError;

  int get unreadNotificationsCount =>
      notifications.where((n) => !n.isRead).length;

  void _handleSessionExpired() {
    feedPosts = [];
    mySessions = [];
    sessionStats = const SessionStats();
    myClubs = [];
    notifications = [];
    dismissedPinIds.clear();
    notifyListeners();
  }

  Future<void> bootstrap() async {
    await _loadPreferences();
    await _api.init();
    if (_api.isAuthenticated) {
      await refreshAll();
    }
    notifyListeners();
  }

  Future<void> onAuthSuccess() async {
    await refreshAll();
    notifyListeners();
  }

  Future<void> enterDemoMode() async {
    await _loadPreferences();
    await _api.enterDemoMode();
    await refreshAll();
    notifyListeners();
  }

  Future<void> logout() async {
    await _api.logout();
    _handleSessionExpired();
  }

  Future<void> refreshAll() async {
    await loadVtmisStations();
    await Future.wait([
      loadFeed(),
      loadSpots(),
      loadMySessionsAndStats(),
      loadListings(),
      loadMyClubs(),
      loadNotifications(),
    ]);
  }

  // --- WIND & VTMIS ---

  Future<void> loadVtmisStations() async {
    try {
      final list = await _api.getVtmisStations();
      vtmisStations = {for (final s in list) s.id: s};
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshVtmisStations() async {
    try {
      final list = await _api.refreshVtmisStations();
      vtmisStations = {for (final s in list) s.id: s};
      notifyListeners();
    } catch (_) {}
  }

  VtmisStation? getVtmisForSpot(Spot spot) {
    final stationId = spot.vtmisStationId;
    if (stationId == null || stationId.isEmpty) return null;
    return vtmisStations[stationId] ?? DemoStore.instance.vtmisStations[stationId];
  }

  SpotForecast getForecastForSpot(Spot spot) {
    final cached = forecastsBySpotId[spot.id];
    if (cached != null) return cached;
    return DemoStore.instance.buildForecastForSpot(spot);
  }

  Future<SpotForecast> loadSpotForecast(Spot spot) async {
    final fc = await _api.getSpotForecast(spot);
    forecastsBySpotId[spot.id] = fc;
    if (fc.liveStation != null) {
      vtmisStations[fc.liveStation!.id] = fc.liveStation!;
    }
    notifyListeners();
    return fc;
  }

  ({double kts, String dir, double deg, bool live})? getCurrentWind(Spot spot) {
    final v = getVtmisForSpot(spot);
    if (v != null) {
      return (
        kts: v.kts,
        dir: v.direction,
        deg: v.flowDeg.toDouble(),
        live: true,
      );
    }
    final parsed = WindMath.parseLiveWindText(spot.liveWind);
    if (parsed != null) {
      return (kts: parsed.kts, dir: parsed.dir, deg: parsed.deg, live: false);
    }
    return null;
  }

  bool? isSpotOffshore(Spot spot) {
    final w = getCurrentWind(spot);
    if (w == null) return null;
    final allowed = WindMath.isDirAllowed(spot.bestWindDirections ?? '', w.dir);
    return allowed == null ? null : !allowed;
  }

  KiteFitResult? computeSpotKiteFit(Spot spot) {
    final w = getCurrentWind(spot);
    if (w == null) return null;
    return computeKiteFit(
      kts: w.kts,
      dir: w.dir,
      deg: w.deg,
      live: w.live,
      bestWindDirections: spot.bestWindDirections ?? '',
      sports: spot.sports,
      quiver: currentUser?.kites ?? const [9, 12],
    );
  }

  Future<void> toggleFavoriteSpot(String spotId) async {
    final next = Set<String>.from(favoriteSpotIds);
    if (!next.remove(spotId)) {
      next.add(spotId);
    }
    favoriteSpotIds = next;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_favoritesPrefKey, favoriteSpotIds.toList());
    } catch (_) {}
  }

  void dismissPin(String postId) {
    dismissedPinIds.add(postId);
    notifyListeners();
  }

  void setSportFilter(String sport) {
    if (spotSportFilter == sport) return;
    spotSportFilter = sport;
    notifyListeners();
  }

  void setCompareDay(int dayIdx) {
    compareDayIdx = dayIdx.clamp(0, 2);
    notifyListeners();
  }

  // --- FEED ---

  Future<void> loadFeed({String? scope}) async {
    if (scope != null) {
      feedScope = scope;
    }
    isLoadingFeed = true;
    feedError = null;
    notifyListeners();

    try {
      final apiScope = feedScope == 'following' ? 'following' : 'all';
      var items = await _api.getFeed(scope: apiScope);
      if (feedScope == 'spots') {
        items = items
            .where((p) => p.spotId != null && favoriteSpotIds.contains(p.spotId))
            .toList();
      } else if (feedScope == 'following' && _api.isDemoMode) {
        final me = currentUser?.id;
        items = items.where((p) {
          if (p.userId == me) return true;
          final prof = DemoStore.instance.publicProfiles[p.userId];
          return prof?.isFollowedByCurrentUser ?? false;
        }).toList();
      } else if (feedScope == 'sessions') {
        items = items.where((p) => p.kiteSessionId != null).toList();
      }
      feedPosts = items;
    } catch (e) {
      feedError = e.toString();
    } finally {
      isLoadingFeed = false;
      notifyListeners();
    }
  }

  Future<Post> createPost({
    required String content,
    String? spotId,
    String? kiteSessionId,
    String? mediaUrl,
    List<PostMedia>? mediaItems,
    PostQuote? quote,
    ConditionReport? report,
    PostSessionSummary? sessionSummary,
  }) async {
    final created = await _api.createPost(
      content: content,
      spotId: spotId,
      kiteSessionId: kiteSessionId,
      mediaUrl: mediaUrl,
      mediaItems: mediaItems,
      quote: quote,
      report: report,
      sessionSummary: sessionSummary,
    );
    feedPosts = [created, ...feedPosts];
    notifyListeners();
    return created;
  }

  Future<Post> quoteToFeed(
    PostQuote quote,
    String comment, {
    String? spotId,
  }) async {
    final text = comment.trim().isNotEmpty ? comment.trim() : quote.title;
    final created = await createPost(
      content: text,
      spotId: spotId,
      quote: quote,
    );
    if (quote.kind == 'post') {
      final idx = feedPosts.indexWhere((p) => p.id == quote.refId);
      if (idx >= 0) {
        feedPosts[idx].quotesCount += 1;
      }
    }
    notifyListeners();
    return created;
  }

  void toggleSavePost(String postId) {
    final idx = feedPosts.indexWhere((p) => p.id == postId);
    if (idx < 0) return;
    feedPosts[idx].isSavedByCurrentUser = !feedPosts[idx].isSavedByCurrentUser;
    notifyListeners();
  }

  Future<void> logSessionAndOptionalPost({
    required String spotId,
    required int durationMinutes,
    required double windSpeedKnots,
    required double kiteSize,
    required int boardType,
    double? maxJumpHeightMeters,
    String? notes,
    required bool shareToFeed,
  }) async {
    final createdSession = await _api.logSession(
      spotId: spotId,
      sessionDate: DateTime.now(),
      durationMinutes: durationMinutes,
      windSpeedKnots: windSpeedKnots,
      kiteSize: kiteSize,
      boardType: boardType,
      maxJumpHeightMeters: maxJumpHeightMeters,
      notes: notes,
    );

    mySessions = [createdSession, ...mySessions];
    _recalculateStatsLocally();

    final spotIdx = spots.indexWhere((s) => s.id == spotId);
    if (spotIdx >= 0) {
      spots[spotIdx] = spots[spotIdx].copyWith(
        sessionsCount: spots[spotIdx].sessionsCount + 1,
      );
    }

    if (shareToFeed) {
      final boardLabel = BoardTypeInfo.label(boardType);
      final trimmedNotes = notes?.trim() ?? '';
      final content = trimmedNotes.isNotEmpty
          ? trimmedNotes
          : 'Отлична сесия на ${createdSession.spotName} с $kiteSize m² $boardLabel.';
      await createPost(
        content: content,
        spotId: spotId,
        kiteSessionId: createdSession.id,
        sessionSummary: PostSessionSummary(
          durationMinutes: durationMinutes,
          kiteSize: kiteSize,
          boardLabel: boardLabel,
          jumpHeightMeters: maxJumpHeightMeters,
          windKnots: windSpeedKnots,
        ),
      );
    }

    if (!_api.isDemoMode) {
      try {
        sessionStats = await _api.getSessionStats();
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> deletePost(String postId) async {
    await _api.deletePost(postId);
    feedPosts = feedPosts.where((p) => p.id != postId).toList();
    notifyListeners();
  }

  Future<void> toggleLike(String postId) async {
    final idx = feedPosts.indexWhere((p) => p.id == postId);
    if (idx < 0) return;

    final post = feedPosts[idx];
    final prevLiked = post.isLikedByCurrentUser;
    final prevCount = post.likesCount;

    post.isLikedByCurrentUser = !prevLiked;
    post.likesCount = (prevCount + (post.isLikedByCurrentUser ? 1 : -1)).clamp(
      0,
      999999,
    );
    notifyListeners();

    try {
      final result = await _api.toggleLike(postId);
      post.isLikedByCurrentUser = result.isLiked;
      post.likesCount = result.likesCount;
      notifyListeners();
    } catch (_) {
      post.isLikedByCurrentUser = prevLiked;
      post.likesCount = prevCount;
      notifyListeners();
    }
  }

  void updatePostCommentCount(String postId, int delta) {
    final idx = feedPosts.indexWhere((p) => p.id == postId);
    if (idx >= 0) {
      feedPosts[idx].commentsCount = (feedPosts[idx].commentsCount + delta)
          .clamp(0, 999999);
      notifyListeners();
    }
  }

  // --- SPOTS & CLUBS ---

  Future<void> loadSpots({
    String? country,
    int? waterType,
    bool clearWaterType = false,
    String? search,
  }) async {
    if (country != null) spotCountryFilter = country;
    if (clearWaterType) {
      spotWaterTypeFilter = null;
    } else if (waterType != null) {
      spotWaterTypeFilter = waterType;
    }
    if (search != null) spotSearchQuery = search;

    isLoadingSpots = true;
    spotsError = null;
    notifyListeners();

    try {
      final loaded = await _api.getSpots(
        country: spotCountryFilter,
        waterType: spotWaterTypeFilter,
        search: spotSearchQuery,
      );
      spots = loaded;
      for (final spot in loaded.take(12)) {
        _prefetchClubSilent(spot.id);
      }
    } catch (e) {
      spotsError = e.toString();
    } finally {
      isLoadingSpots = false;
      notifyListeners();
    }
  }

  Future<void> _prefetchClubSilent(String spotId) async {
    try {
      final club = await _api.getClubBySpot(spotId);
      if (clubsBySpotId[spotId]?.id != club?.id ||
          clubsBySpotId[spotId]?.currentUserMembershipStatus !=
              club?.currentUserMembershipStatus) {
        clubsBySpotId[spotId] = club;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<Spot> createSpot({
    required String name,
    required String country,
    String? region,
    double latitude = 42.4167,
    double longitude = 27.6486,
    int waterType = 1,
    required String bestWindDirections,
    String? description,
    String? imageUrl,
  }) async {
    final created = await _api.createSpot(
      name: name,
      country: country,
      region: region,
      latitude: latitude,
      longitude: longitude,
      waterType: waterType,
      bestWindDirections: bestWindDirections,
      description: description,
      imageUrl: imageUrl,
    );
    spots = [created, ...spots];
    notifyListeners();
    return created;
  }

  Future<SpotClub?> refreshClubForSpot(String spotId) async {
    final club = await _api.getClubBySpot(spotId);
    clubsBySpotId[spotId] = club;
    await loadMyClubs();
    notifyListeners();
    return club;
  }

  Future<void> loadMyClubs() async {
    try {
      myClubs = await _api.getMyClubs();
      for (final club in myClubs) {
        clubsBySpotId[club.spotId] = club;
      }
      notifyListeners();
    } catch (_) {}
  }

  // --- SESSIONS & STATS ---

  Future<void> loadMySessionsAndStats() async {
    isLoadingSessions = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        _api.getMySessions(),
        _api.getSessionStats(),
      ]);
      mySessions = results[0] as List<KiteSession>;
      sessionStats = results[1] as SessionStats;
    } catch (_) {
    } finally {
      isLoadingSessions = false;
      notifyListeners();
    }
  }

  Future<KiteSession> logSession({
    required String spotId,
    required DateTime sessionDate,
    required int durationMinutes,
    required double windSpeedKnots,
    required double kiteSize,
    required int boardType,
    double? maxJumpHeightMeters,
    String? notes,
    bool shareToFeed = false,
  }) async {
    final created = await _api.logSession(
      spotId: spotId,
      sessionDate: sessionDate,
      durationMinutes: durationMinutes,
      windSpeedKnots: windSpeedKnots,
      kiteSize: kiteSize,
      boardType: boardType,
      maxJumpHeightMeters: maxJumpHeightMeters,
      notes: notes,
    );

    mySessions = [created, ...mySessions];
    _recalculateStatsLocally();

    final spotIdx = spots.indexWhere((s) => s.id == spotId);
    if (spotIdx >= 0) {
      spots[spotIdx] = spots[spotIdx].copyWith(
        sessionsCount: spots[spotIdx].sessionsCount + 1,
      );
    }

    if (shareToFeed) {
      final boardLabel = BoardTypeInfo.label(boardType);
      final jumpSegment = maxJumpHeightMeters != null
          ? ', WOO рекорд ${maxJumpHeightMeters.toStringAsFixed(1)} m'
          : '';
      final notesSegment =
          (notes != null && notes.trim().isNotEmpty) ? '\n${notes.trim()}' : '';
      final postContent =
          'Записана сесия на ${created.spotName}: $durationMinutes мин | '
          '${windSpeedKnots.toStringAsFixed(0)} kn | '
          '${kiteSize.toStringAsFixed(0)} m2 $boardLabel$jumpSegment$notesSegment';

      try {
        await createPost(
          content: postContent,
          spotId: spotId,
          kiteSessionId: created.id,
        );
      } catch (_) {}
    }

    if (!_api.isDemoMode) {
      try {
        sessionStats = await _api.getSessionStats();
      } catch (_) {}
    }
    notifyListeners();
    return created;
  }

  Future<void> deleteSession(String sessionId) async {
    await _api.deleteSession(sessionId);
    mySessions = mySessions.where((s) => s.id != sessionId).toList();
    _recalculateStatsLocally();
    if (!_api.isDemoMode) {
      try {
        sessionStats = await _api.getSessionStats();
      } catch (_) {}
    }
    notifyListeners();
  }

  void _recalculateStatsLocally() {
    if (mySessions.isEmpty) {
      sessionStats = const SessionStats();
      return;
    }
    var totalMinutes = 0;
    double? maxJump;
    final countsBySpot = <String, int>{};
    for (final s in mySessions) {
      totalMinutes += s.durationMinutes;
      if (s.maxJumpHeightMeters != null &&
          (maxJump == null || s.maxJumpHeightMeters! > maxJump)) {
        maxJump = s.maxJumpHeightMeters;
      }
      countsBySpot[s.spotName] = (countsBySpot[s.spotName] ?? 0) + 1;
    }
    String? favSpot;
    var best = -1;
    countsBySpot.forEach((spot, count) {
      if (count > best) {
        best = count;
        favSpot = spot;
      }
    });
    sessionStats = SessionStats(
      totalSessions: mySessions.length,
      totalMinutesOnWater: totalMinutes,
      maxJumpHeightRecord: maxJump,
      favoriteSpotName: favSpot,
    );
  }

  // --- PROFILE ---

  Future<User> updateProfile({
    String? fullName,
    String? bio,
    int? skillLevel,
    String? homeSpotId,
    String? avatarUrl,
  }) async {
    final updated = await _api.updateProfile(
      fullName: fullName,
      bio: bio,
      skillLevel: skillLevel,
      homeSpotId: homeSpotId,
      avatarUrl: avatarUrl,
    );
    notifyListeners();
    return updated;
  }

  // --- MARKETPLACE ---

  Future<void> loadListings({
    String? category,
    String? condition,
    String? search,
    bool? onlySaved,
  }) async {
    if (category != null) listingCategoryFilter = category;
    if (condition != null) listingConditionFilter = condition;
    if (search != null) listingSearchQuery = search;
    if (onlySaved != null) listingOnlySaved = onlySaved;

    isLoadingMarket = true;
    marketError = null;
    notifyListeners();

    try {
      listings = await _api.getListings(
        category: listingCategoryFilter,
        condition: listingConditionFilter,
        search: listingSearchQuery,
        onlySaved: listingOnlySaved,
      );
    } catch (e) {
      marketError = e.toString();
    } finally {
      isLoadingMarket = false;
      notifyListeners();
    }
  }

  Future<MarketplaceListing> createListing({
    required String title,
    required String category,
    required String condition,
    required double priceBgn,
    int? year,
    String? size,
    required String location,
    required String description,
    List<String>? imageUrls,
  }) async {
    final created = await _api.createListing(
      title: title,
      category: category,
      condition: condition,
      priceBgn: priceBgn,
      year: year,
      size: size,
      location: location,
      description: description,
      imageUrls: imageUrls,
    );
    listings = [created, ...listings];
    notifyListeners();
    return created;
  }

  Future<void> toggleSaveListing(String listingId) async {
    final idx = listings.indexWhere((l) => l.id == listingId);
    if (idx >= 0) {
      listings[idx].isSavedByCurrentUser = !listings[idx].isSavedByCurrentUser;
      notifyListeners();
    }
    try {
      final saved = await _api.toggleSaveListing(listingId);
      if (idx >= 0) {
        listings[idx].isSavedByCurrentUser = saved;
        if (listingOnlySaved && !saved) {
          listings = listings.where((l) => l.id != listingId).toList();
        }
        notifyListeners();
      }
    } catch (_) {
      if (idx >= 0) {
        listings[idx].isSavedByCurrentUser =
            !listings[idx].isSavedByCurrentUser;
        notifyListeners();
      }
    }
  }

  Future<void> toggleListingSold(String listingId) async {
    final idx = listings.indexWhere((l) => l.id == listingId);
    final currentSold = idx >= 0 ? listings[idx].isSold : false;
    final nextSold = await _api.toggleListingSold(listingId, isSold: !currentSold);
    if (idx >= 0) {
      listings[idx].isSold = nextSold;
      notifyListeners();
    }
  }

  Future<void> deleteListing(String listingId) async {
    await _api.deleteListing(listingId);
    listings = listings.where((l) => l.id != listingId).toList();
    notifyListeners();
  }

  // --- NOTIFICATIONS & WIND ALERTS ---

  Future<void> loadNotifications() async {
    isLoadingNotifications = true;
    notifyListeners();
    try {
      notifications = await _api.getNotifications();
    } catch (_) {
    } finally {
      isLoadingNotifications = false;
      notifyListeners();
    }
  }

  Future<void> markAllNotificationsRead() async {
    await _api.markAllNotificationsRead();
    for (final n in notifications) {
      n.isRead = true;
    }
    notifyListeners();
  }

  Future<bool> toggleWindAlert(
    String spotId, {
    double minWindKnots = 16.0,
  }) async {
    final nextEnabled = !windAlertSpotIds.contains(spotId);
    await _api.setWindAlert(
      spotId,
      minWindKnots: minWindKnots,
      enabled: nextEnabled,
    );
    if (nextEnabled) {
      windAlertSpotIds.add(spotId);
    } else {
      windAlertSpotIds.remove(spotId);
    }
    notifyListeners();
    return nextEnabled;
  }
}
