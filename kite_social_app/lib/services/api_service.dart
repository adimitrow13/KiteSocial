import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show VoidCallback;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_constants.dart';
import '../models/models.dart';
import 'demo_store.dart';

/// Structured exception carrying HTTP status codes and extracted ProblemDetails text.
class ApiException implements Exception {
  final int? statusCode;
  final String message;
  final bool isNetworkError;

  const ApiException({
    this.statusCode,
    required this.message,
    this.isNetworkError = false,
  });

  bool get isLocked => statusCode == 423;
  bool get isRateLimited => statusCode == 429;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Centralized REST client with RFC 7807 ProblemDetails parsing, JWT refresh, and demo fallback.
class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  static const String _tokenKey = 'auth_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const Duration _timeout = Duration(seconds: 10);

  String? _authToken;
  String? _refreshToken;
  User? _currentUser;
  bool _isDemoMode = false;
  Future<bool>? _refreshInFlight;
  VoidCallback? onSessionExpired;

  User? get currentUser => _currentUser;
  String? get authToken => _authToken;
  bool get isAuthenticated => _authToken != null || _isDemoMode;
  bool get isDemoMode => _isDemoMode;

  /// Parses RFC 7807 ProblemDetails (`detail`, `title`, `errors`, `message`) cleanly.
  static String extractErrorMessage(
    int statusCode,
    String body, {
    String fallback = 'Възникна грешка при заявката.',
  }) {
    if (statusCode == 423) {
      final parsed = _tryExtractProblemText(body);
      return parsed ??
          'Акаунтът е временно заключен поради твърде много неуспешни опити.';
    }
    if (statusCode == 429) {
      final parsed = _tryExtractProblemText(body);
      return parsed ??
          'Твърде много опити. Моля изчакайте минута преди нов опит.';
    }

    final parsed = _tryExtractProblemText(body);
    if (parsed != null && parsed.isNotEmpty) {
      return parsed;
    }
    return fallback;
  }

  static String? _tryExtractProblemText(String body) {
    if (body.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return null;

      final detail = decoded['detail']?.toString().trim();
      final message = decoded['message']?.toString().trim();
      final title = decoded['title']?.toString().trim();
      final errors = decoded['errors'];

      if (errors is Map<String, dynamic> && errors.isNotEmpty) {
        final parts = <String>[];
        for (final entry in errors.entries) {
          final val = entry.value;
          if (val is List) {
            for (final item in val) {
              parts.add(item.toString());
            }
          } else if (val != null) {
            parts.add(val.toString());
          }
        }
        if (parts.isNotEmpty) return parts.join(' ');
      } else if (errors is List && errors.isNotEmpty) {
        return errors.map((e) => e.toString()).join(' ');
      }

      if (detail != null && detail.isNotEmpty) return detail;
      if (message != null && message.isNotEmpty) return message;
      if (title != null && title.isNotEmpty) return title;
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _authToken = prefs.getString(_tokenKey);
      _refreshToken = prefs.getString(_refreshTokenKey);
      if (_authToken != null) {
        await fetchCurrentUser();
      }
    } catch (_) {}
  }

  Future<void> enterDemoMode() async {
    DemoStore.instance.ensureInitialized();
    _isDemoMode = true;
    _authToken = null;
    _refreshToken = null;
    _currentUser = DemoStore.instance.demoUser;
  }

  Future<void> _persistTokens(String token, String? refreshToken) async {
    _authToken = token;
    if (refreshToken != null && refreshToken.isNotEmpty) {
      _refreshToken = refreshToken;
    }
    _isDemoMode = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      if (_refreshToken != null) {
        await prefs.setString(_refreshTokenKey, _refreshToken!);
      }
    } catch (_) {}
  }

  Future<void> _clearLocalSession() async {
    _authToken = null;
    _refreshToken = null;
    _currentUser = null;
    _isDemoMode = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
      await prefs.remove(_refreshTokenKey);
    } catch (_) {}
  }

  Map<String, String> _headers({bool requiresAuth = true}) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (requiresAuth && _authToken != null) {
      headers['Authorization'] = 'Bearer $_authToken';
    }
    return headers;
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = Uri.parse('${ApiConstants.baseUrl}$path');
    if (query == null || query.isEmpty) return base;
    return base.replace(queryParameters: query);
  }

  Future<http.Response> _execute(
    Future<http.Response> Function() requestFn, {
    bool allowAuthRetry = true,
  }) async {
    http.Response response;
    try {
      response = await requestFn().timeout(_timeout);
    } on SocketException {
      throw const ApiException(
        message: 'Няма връзка със сървъра. Проверете дали API работи.',
        isNetworkError: true,
      );
    } on TimeoutException {
      throw const ApiException(
        message: 'Сървърът не отговори навреме.',
        isNetworkError: true,
      );
    } on http.ClientException {
      throw const ApiException(
        message: 'Мрежова грешка при връзка със сървъра.',
        isNetworkError: true,
      );
    }

    if (response.statusCode == 401 && allowAuthRetry && _refreshToken != null) {
      final refreshed = await _refreshSessionOnce();
      if (refreshed) {
        try {
          response = await requestFn().timeout(_timeout);
        } on SocketException {
          throw const ApiException(
            message: 'Няма връзка със сървъра.',
            isNetworkError: true,
          );
        } on http.ClientException {
          throw const ApiException(
            message: 'Мрежова грешка при повторен опит.',
            isNetworkError: true,
          );
        }
      } else {
        await _clearLocalSession();
        onSessionExpired?.call();
      }
    }

    return response;
  }

  Future<bool> _refreshSessionOnce() {
    if (_refreshInFlight != null) return _refreshInFlight!;
    _refreshInFlight = _performRefresh().whenComplete(() {
      _refreshInFlight = null;
    });
    return _refreshInFlight!;
  }

  Future<bool> _performRefresh() async {
    final token = _refreshToken;
    if (token == null || token.isEmpty) return false;
    try {
      final response = await http
          .post(
            _uri(ApiConstants.refresh),
            headers: _headers(requiresAuth: false),
            body: jsonEncode({'refreshToken': token}),
          )
          .timeout(_timeout);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final newToken = data['token']?.toString() ?? '';
        final newRefresh = data['refreshToken']?.toString();
        if (newToken.isEmpty) return false;
        await _persistTokens(newToken, newRefresh);
        if (data['user'] is Map<String, dynamic>) {
          _currentUser = User.fromJson(data['user'] as Map<String, dynamic>);
        }
        return true;
      }
    } catch (_) {}
    return false;
  }

  ApiException _buildException(
    http.Response response, {
    required String fallback,
  }) {
    return ApiException(
      statusCode: response.statusCode,
      message: extractErrorMessage(
        response.statusCode,
        response.body,
        fallback: fallback,
      ),
    );
  }

  // --- AUTHENTICATION ---

  Future<User> login(String usernameOrEmail, String password) async {
    final response = await _execute(
      () => http.post(
        _uri(ApiConstants.login),
        headers: _headers(requiresAuth: false),
        body: jsonEncode({
          'usernameOrEmail': usernameOrEmail,
          'password': password,
        }),
      ),
      allowAuthRetry: false,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      await _persistTokens(
        data['token'].toString(),
        data['refreshToken']?.toString(),
      );
      _currentUser = User.fromJson(data['user'] as Map<String, dynamic>);
      return _currentUser!;
    }
    throw _buildException(
      response,
      fallback: 'Невалидно потребителско име или парола.',
    );
  }

  Future<User> register({
    required String email,
    required String username,
    required String password,
    required String fullName,
    int skillLevel = 1,
    String? homeSpotId,
  }) async {
    final payload = <String, dynamic>{
      'email': email,
      'username': username,
      'password': password,
      'fullName': fullName,
      'skillLevel': skillLevel,
      if (homeSpotId != null && homeSpotId.isNotEmpty) 'homeSpotId': homeSpotId,
    };

    final response = await _execute(
      () => http.post(
        _uri(ApiConstants.register),
        headers: _headers(requiresAuth: false),
        body: jsonEncode(payload),
      ),
      allowAuthRetry: false,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      await _persistTokens(
        data['token'].toString(),
        data['refreshToken']?.toString(),
      );
      _currentUser = User.fromJson(data['user'] as Map<String, dynamic>);
      if (homeSpotId != null &&
          homeSpotId.isNotEmpty &&
          _currentUser!.homeSpotId == null) {
        try {
          _currentUser = await updateProfile(homeSpotId: homeSpotId);
        } catch (_) {}
      }
      return _currentUser!;
    }
    throw _buildException(response, fallback: 'Грешка при регистрация.');
  }

  Future<String> forgotPassword(String email) async {
    final response = await _execute(
      () => http.post(
        _uri(ApiConstants.forgotPassword),
        headers: _headers(requiresAuth: false),
        body: jsonEncode({'email': email}),
      ),
      allowAuthRetry: false,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['message']?.toString() ??
          'Ако имейлът съществува, изпратихме инструкции за възстановяване.';
    }
    throw _buildException(
      response,
      fallback: 'Неуспешно изпращане на заявка за парола.',
    );
  }

  Future<void> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    final response = await _execute(
      () => http.post(
        _uri(ApiConstants.resetPassword),
        headers: _headers(requiresAuth: false),
        body: jsonEncode({
          'email': email,
          'token': token,
          'newPassword': newPassword,
        }),
      ),
      allowAuthRetry: false,
    );
    if (response.statusCode != 200) {
      throw _buildException(response, fallback: 'Неуспешна смяна на паролата.');
    }
  }

  Future<User> externalLogin({
    required String provider, // 'google' | 'apple'
    required String idToken,
    String? fullName,
  }) async {
    final path = provider == 'apple'
        ? ApiConstants.externalApple
        : ApiConstants.externalGoogle;

    final response = await _execute(
      () => http.post(
        _uri(path),
        headers: _headers(requiresAuth: false),
        body: jsonEncode({
          'idToken': idToken,
          if (fullName != null && fullName.isNotEmpty) 'fullName': fullName,
        }),
      ),
      allowAuthRetry: false,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      await _persistTokens(
        data['token'].toString(),
        data['refreshToken']?.toString(),
      );
      _currentUser = User.fromJson(data['user'] as Map<String, dynamic>);
      return _currentUser!;
    }
    throw _buildException(
      response,
      fallback: 'Външният вход не е наличен в момента.',
    );
  }

  Future<void> logout() async {
    final refresh = _refreshToken;
    if (refresh != null && refresh.isNotEmpty && !_isDemoMode) {
      try {
        await http
            .post(
              _uri(ApiConstants.revoke),
              headers: _headers(),
              body: jsonEncode({'refreshToken': refresh}),
            )
            .timeout(const Duration(seconds: 4));
      } catch (_) {}
    }
    await _clearLocalSession();
  }

  Future<User?> fetchCurrentUser() async {
    if (_isDemoMode) return DemoStore.instance.demoUser;
    if (_authToken == null) return null;
    try {
      final response = await _execute(
        () => http.get(_uri(ApiConstants.currentUser), headers: _headers()),
      );
      if (response.statusCode == 200) {
        _currentUser = User.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>,
        );
        return _currentUser;
      }
    } catch (_) {}
    return _currentUser;
  }

  // --- USERS & FOLLOW ---

  Future<PublicUserProfile> getPublicProfile(String userId) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return DemoStore.instance.publicProfiles[userId] ??
          PublicUserProfile(
            id: userId,
            username: 'kiter',
            fullName: 'Кайт Райдър',
            skillLevel: SkillLevelInfo.intermediate,
            followersCount: 12,
            followingCount: 9,
            sessionsCount: 5,
            isFollowedByCurrentUser: false,
            createdAtUtc: DateTime.now(),
          );
    }

    final response = await _execute(
      () => http.get(_uri(ApiConstants.userById(userId)), headers: _headers()),
    );
    if (response.statusCode == 200) {
      return PublicUserProfile.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    throw _buildException(response, fallback: 'Профилът не е намерен.');
  }

  Future<User> updateProfile({
    String? fullName,
    String? bio,
    int? skillLevel,
    String? homeSpotId,
    String? avatarUrl,
  }) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      String? spotName = DemoStore.instance.demoUser.homeSpotName;
      if (homeSpotId != null) {
        final found = DemoStore.instance.spots.where((s) => s.id == homeSpotId);
        if (found.isNotEmpty) spotName = found.first.name;
      }
      DemoStore.instance.demoUser = DemoStore.instance.demoUser.copyWith(
        fullName: fullName,
        bio: bio,
        skillLevel: skillLevel,
        homeSpotId: homeSpotId,
        homeSpotName: spotName,
        avatarUrl: avatarUrl,
      );
      _currentUser = DemoStore.instance.demoUser;
      return _currentUser!;
    }

    final response = await _execute(
      () => http.put(
        _uri(ApiConstants.updateProfile),
        headers: _headers(),
        body: jsonEncode({
          if (fullName != null) 'fullName': fullName,
          if (bio != null) 'bio': bio,
          if (skillLevel != null) 'skillLevel': skillLevel,
          'homeSpotId': (homeSpotId != null && homeSpotId.isNotEmpty)
              ? homeSpotId
              : null,
          if (avatarUrl != null) 'avatarUrl': avatarUrl,
        }),
      ),
    );
    if (response.statusCode == 200) {
      _currentUser = User.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
      return _currentUser!;
    }
    throw _buildException(
      response,
      fallback: 'Грешка при обновяване на профила.',
    );
  }

  Future<({bool isFollowing, int followersCount})> toggleFollow(
    String userId, {
    required bool currentlyFollowing,
  }) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      final prof = DemoStore.instance.publicProfiles[userId];
      final nextFollow = !currentlyFollowing;
      final nextCount = prof != null
          ? (prof.followersCount + (nextFollow ? 1 : -1)).clamp(0, 999999)
          : (nextFollow ? 1 : 0);
      if (prof != null) {
        DemoStore.instance.publicProfiles[userId] = prof.copyWith(
          isFollowedByCurrentUser: nextFollow,
          followersCount: nextCount,
        );
      }
      return (isFollowing: nextFollow, followersCount: nextCount);
    }

    final uri = _uri(ApiConstants.userFollow(userId));
    final response = await _execute(
      () => currentlyFollowing
          ? http.delete(uri, headers: _headers())
          : http.post(uri, headers: _headers()),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return (
        isFollowing: data['isFollowing'] as bool? ?? !currentlyFollowing,
        followersCount: (data['followersCount'] as num?)?.toInt() ?? 0,
      );
    }
    throw _buildException(response, fallback: 'Неуспешно следване.');
  }

  Future<List<UserSummary>> getFollowList(
    String userId, {
    required bool followers,
  }) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return DemoStore.instance.publicProfiles.values
          .where((p) => p.id != userId)
          .map(
            (p) => UserSummary(
              id: p.id,
              username: p.username,
              fullName: p.fullName,
              avatarUrl: p.avatarUrl,
              skillLevel: p.skillLevel,
              homeSpotName: p.homeSpotName,
              isFollowedByCurrentUser: p.isFollowedByCurrentUser,
            ),
          )
          .toList();
    }

    final path = followers
        ? ApiConstants.userFollowers(userId)
        : ApiConstants.userFollowing(userId);
    final response = await _execute(
      () => http.get(_uri(path), headers: _headers()),
    );
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(UserSummary.fromJson)
          .toList();
    }
    throw _buildException(response, fallback: 'Грешка при зареждане.');
  }

  // --- SPOTS & WIND ---

  Future<List<Spot>> getSpots({
    String? country,
    String? search,
    int? waterType,
    String? sport,
  }) async {
    if (_isDemoMode) {
      return _filterDemoSpots(
        country: country,
        search: search,
        waterType: waterType,
        sport: sport,
      );
    }

    final query = <String, String>{};
    if (country != null && country.isNotEmpty && country != 'Всички') {
      query['country'] = country;
    }
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    if (waterType != null) {
      query['waterType'] = waterType.toString();
    }
    if (sport != null && sport.isNotEmpty && sport != 'Всички') {
      query['sport'] = sport;
    }

    try {
      final response = await _execute(
        () => http.get(
          _uri(ApiConstants.spots, query),
          headers: _headers(requiresAuth: false),
        ),
      );
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list
            .whereType<Map<String, dynamic>>()
            .map(Spot.fromJson)
            .toList();
      }
      throw _buildException(
        response,
        fallback: 'Грешка при зареждане на спотовете.',
      );
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        return _filterDemoSpots(
          country: country,
          search: search,
          waterType: waterType,
          sport: sport,
        );
      }
      rethrow;
    }
  }

  List<Spot> _filterDemoSpots({
    String? country,
    String? search,
    int? waterType,
    String? sport,
  }) {
    DemoStore.instance.ensureInitialized();
    return DemoStore.instance.spots.where((s) {
      if (country != null &&
          country.isNotEmpty &&
          country != 'Всички' &&
          s.country.toLowerCase() != country.toLowerCase()) {
        return false;
      }
      if (waterType != null && s.waterType != waterType) return false;
      if (sport != null &&
          sport.isNotEmpty &&
          sport != 'Всички' &&
          !s.sports.contains(sport)) {
        return false;
      }
      if (search != null && search.trim().isNotEmpty) {
        final q = search.trim().toLowerCase();
        final match = s.name.toLowerCase().contains(q) ||
            s.shortName.toLowerCase().contains(q) ||
            s.country.toLowerCase().contains(q) ||
            (s.region?.toLowerCase().contains(q) ?? false);
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  Future<List<VtmisStation>> getVtmisStations() async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return DemoStore.instance.vtmisStations.values.toList();
    }

    try {
      final response = await _execute(
        () => http.get(
          _uri(ApiConstants.windVtmis),
          headers: _headers(requiresAuth: false),
        ),
      );
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list
            .whereType<Map<String, dynamic>>()
            .map(VtmisStation.fromJson)
            .toList();
      }
    } catch (_) {}
    DemoStore.instance.ensureInitialized();
    return DemoStore.instance.vtmisStations.values.toList();
  }

  Future<List<VtmisStation>> refreshVtmisStations() async {
    if (_isDemoMode) {
      return DemoStore.instance.refreshVtmisTick();
    }

    try {
      final response = await _execute(
        () => http.post(
          _uri(ApiConstants.windVtmisRefresh),
          headers: _headers(requiresAuth: false),
        ),
      );
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list
            .whereType<Map<String, dynamic>>()
            .map(VtmisStation.fromJson)
            .toList();
      }
    } catch (_) {}
    return DemoStore.instance.refreshVtmisTick();
  }

  Future<SpotForecast> getSpotForecast(Spot spot) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return DemoStore.instance.buildForecastForSpot(spot);
    }

    try {
      final response = await _execute(
        () => http.get(
          _uri(ApiConstants.spotForecast(spot.id)),
          headers: _headers(requiresAuth: false),
        ),
      );
      if (response.statusCode == 200) {
        return SpotForecast.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>,
        );
      }
    } catch (_) {}
    DemoStore.instance.ensureInitialized();
    return DemoStore.instance.buildForecastForSpot(spot);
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
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      final spot = Spot(
        id: 'spot-${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        country: country,
        region: region,
        latitude: latitude,
        longitude: longitude,
        waterType: waterType,
        bestWindDirections: bestWindDirections,
        description: description,
        imageUrl: imageUrl,
        createdById: _currentUser?.id,
        createdByName: _currentUser?.fullName,
      );
      DemoStore.instance.spots.insert(0, spot);
      return spot;
    }

    final response = await _execute(
      () => http.post(
        _uri(ApiConstants.spots),
        headers: _headers(),
        body: jsonEncode({
          'name': name,
          'country': country,
          'region': region,
          'latitude': latitude,
          'longitude': longitude,
          'waterType': waterType,
          'bestWindDirections': bestWindDirections,
          'description': description,
          'imageUrl': imageUrl,
        }),
      ),
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return Spot.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw _buildException(response, fallback: 'Неуспешно добавяне на спот.');
  }

  Future<List<KiteSession>> getSpotSessions(String spotId) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return DemoStore.instance.sessions
          .where((s) => s.spotId == spotId)
          .toList();
    }

    try {
      final response = await _execute(
        () => http.get(
          _uri(ApiConstants.spotSessions(spotId)),
          headers: _headers(requiresAuth: false),
        ),
      );
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list
            .whereType<Map<String, dynamic>>()
            .map(KiteSession.fromJson)
            .toList();
      }
      throw _buildException(
        response,
        fallback: 'Грешка при зареждане на сесиите за спота.',
      );
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        DemoStore.instance.ensureInitialized();
        return DemoStore.instance.sessions
            .where((s) => s.spotId == spotId)
            .toList();
      }
      rethrow;
    }
  }

  // --- SESSIONS ---

  Future<List<KiteSession>> getMySessions() async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return List.from(DemoStore.instance.sessions);
    }

    try {
      final response = await _execute(
        () => http.get(_uri(ApiConstants.mySessions), headers: _headers()),
      );
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list
            .whereType<Map<String, dynamic>>()
            .map(KiteSession.fromJson)
            .toList();
      }
      throw _buildException(
        response,
        fallback: 'Грешка при зареждане на сесиите.',
      );
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        DemoStore.instance.ensureInitialized();
        return List.from(DemoStore.instance.sessions);
      }
      rethrow;
    }
  }

  Future<SessionStats> getSessionStats() async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return DemoStore.instance.computeStats();
    }

    try {
      final response = await _execute(
        () => http.get(_uri(ApiConstants.sessionStats), headers: _headers()),
      );
      if (response.statusCode == 200) {
        return SessionStats.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>,
        );
      }
    } catch (_) {}
    return const SessionStats();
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
  }) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      final spot = DemoStore.instance.spots.firstWhere(
        (s) => s.id == spotId,
        orElse: () => DemoStore.instance.spots.first,
      );
      final created = KiteSession(
        id: 'sess-${DateTime.now().millisecondsSinceEpoch}',
        userId: DemoStore.instance.demoUser.id,
        userName: DemoStore.instance.demoUser.username,
        spotId: spot.id,
        spotName: spot.name,
        spotCountry: spot.country,
        sessionDate: sessionDate,
        durationMinutes: durationMinutes,
        windSpeedKnots: windSpeedKnots,
        kiteSize: kiteSize,
        boardType: boardType,
        maxJumpHeightMeters: maxJumpHeightMeters,
        notes: notes,
      );
      DemoStore.instance.sessions.insert(0, created);
      return created;
    }

    final response = await _execute(
      () => http.post(
        _uri(ApiConstants.sessions),
        headers: _headers(),
        body: jsonEncode({
          'spotId': spotId,
          'sessionDate': sessionDate.toUtc().toIso8601String(),
          'durationMinutes': durationMinutes,
          'windSpeedKnots': windSpeedKnots,
          'kiteSize': kiteSize,
          'boardType': boardType,
          'maxJumpHeightMeters': maxJumpHeightMeters,
          'notes': notes,
        }),
      ),
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return KiteSession.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    throw _buildException(response, fallback: 'Грешка при записване на сесията.');
  }

  Future<void> deleteSession(String sessionId) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      DemoStore.instance.sessions.removeWhere((s) => s.id == sessionId);
      return;
    }

    final response = await _execute(
      () => http.delete(
        _uri(ApiConstants.sessionById(sessionId)),
        headers: _headers(),
      ),
    );
    if (response.statusCode != 204 && response.statusCode != 200) {
      throw _buildException(
        response,
        fallback: 'Неуспешно изтриване на сесията.',
      );
    }
  }

  // --- POSTS / FEED / COMMENTS ---

  Future<List<Post>> getFeed({
    String? spotId,
    String? userId,
    String? scope,
    int page = 1,
    int pageSize = 20,
  }) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return List.from(DemoStore.instance.posts);
    }

    final query = <String, String>{
      'page': page.toString(),
      'pageSize': pageSize.toString(),
      if (spotId != null && spotId.isNotEmpty) 'spotId': spotId,
      if (userId != null && userId.isNotEmpty) 'userId': userId,
      if (scope != null && scope.isNotEmpty && scope != 'sessions')
        'scope': scope,
    };

    try {
      final response = await _execute(
        () => http.get(_uri(ApiConstants.posts, query), headers: _headers()),
      );
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list
            .whereType<Map<String, dynamic>>()
            .map(Post.fromJson)
            .toList();
      }
      throw _buildException(response, fallback: 'Грешка при зареждане на фийда.');
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        DemoStore.instance.ensureInitialized();
        return List.from(DemoStore.instance.posts);
      }
      rethrow;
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
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      String? spotName;
      if (spotId != null) {
        final match = DemoStore.instance.spots.where((s) => s.id == spotId);
        if (match.isNotEmpty) spotName = match.first.name;
      }
      final post = Post(
        id: 'post-${DateTime.now().millisecondsSinceEpoch}',
        userId: DemoStore.instance.demoUser.id,
        userName: DemoStore.instance.demoUser.username,
        authorFullName: DemoStore.instance.demoUser.fullName,
        badgeType: DemoStore.instance.demoUser.badgeType,
        content: content,
        mediaUrl: mediaUrl,
        mediaItems: mediaItems ?? const [],
        spotId: spotId,
        spotName: spotName,
        kiteSessionId: kiteSessionId,
        quote: quote,
        report: report,
        sessionSummary: sessionSummary,
        likesCount: 0,
        commentsCount: 0,
        isLikedByCurrentUser: false,
        createdAtUtc: DateTime.now(),
      );
      DemoStore.instance.posts.insert(0, post);
      return post;
    }

    final response = await _execute(
      () => http.post(
        _uri(ApiConstants.posts),
        headers: _headers(),
        body: jsonEncode({
          'content': content,
          if (spotId != null && spotId.isNotEmpty) 'spotId': spotId,
          if (kiteSessionId != null && kiteSessionId.isNotEmpty)
            'kiteSessionId': kiteSessionId,
          if (mediaUrl != null && mediaUrl.isNotEmpty) 'mediaUrl': mediaUrl,
          if (mediaItems != null && mediaItems.isNotEmpty)
            'mediaItems': mediaItems.map((m) => m.toJson()).toList(),
        }),
      ),
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return Post.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw _buildException(response, fallback: 'Грешка при публикуване.');
  }

  Future<void> deletePost(String postId) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      DemoStore.instance.posts.removeWhere((p) => p.id == postId);
      return;
    }

    final response = await _execute(
      () => http.delete(_uri(ApiConstants.postById(postId)), headers: _headers()),
    );
    if (response.statusCode != 204 && response.statusCode != 200) {
      throw _buildException(response, fallback: 'Неуспешно изтриване на поста.');
    }
  }

  Future<({bool isLiked, int likesCount})> toggleLike(String postId) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      final idx = DemoStore.instance.posts.indexWhere((p) => p.id == postId);
      if (idx >= 0) {
        final p = DemoStore.instance.posts[idx];
        p.isLikedByCurrentUser = !p.isLikedByCurrentUser;
        p.likesCount = (p.likesCount + (p.isLikedByCurrentUser ? 1 : -1)).clamp(
          0,
          999999,
        );
        return (isLiked: p.isLikedByCurrentUser, likesCount: p.likesCount);
      }
      return (isLiked: false, likesCount: 0);
    }

    final response = await _execute(
      () => http.post(_uri(ApiConstants.postLike(postId)), headers: _headers()),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return (
        isLiked: data['isLiked'] as bool? ?? false,
        likesCount: (data['likesCount'] as num?)?.toInt() ?? 0,
      );
    }
    throw _buildException(response, fallback: 'Грешка при харесване.');
  }

  Future<List<Comment>> getComments(String postId) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return List.from(DemoStore.instance.commentsByPostId[postId] ?? []);
    }

    final response = await _execute(
      () => http.get(
        _uri(ApiConstants.postComments(postId)),
        headers: _headers(requiresAuth: false),
      ),
    );
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(Comment.fromJson)
          .toList();
    }
    throw _buildException(
      response,
      fallback: 'Грешка при зареждане на коментарите.',
    );
  }

  Future<Comment> addComment(String postId, String content) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      final comment = Comment(
        id: 'comm-${DateTime.now().millisecondsSinceEpoch}',
        postId: postId,
        userId: DemoStore.instance.demoUser.id,
        userName: DemoStore.instance.demoUser.username,
        authorFullName: DemoStore.instance.demoUser.fullName,
        badgeType: DemoStore.instance.demoUser.badgeType,
        content: content,
        createdAtUtc: DateTime.now(),
      );
      DemoStore.instance.commentsByPostId
          .putIfAbsent(postId, () => [])
          .add(comment);
      return comment;
    }

    final response = await _execute(
      () => http.post(
        _uri(ApiConstants.postComments(postId)),
        headers: _headers(),
        body: jsonEncode({'content': content}),
      ),
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return Comment.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    throw _buildException(
      response,
      fallback: 'Грешка при добавяне на коментар.',
    );
  }

  Future<void> deleteComment(String postId, String commentId) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      DemoStore.instance.commentsByPostId[postId]?.removeWhere(
        (c) => c.id == commentId,
      );
      return;
    }

    final response = await _execute(
      () => http.delete(
        _uri(ApiConstants.postCommentById(postId, commentId)),
        headers: _headers(),
      ),
    );
    if (response.statusCode != 204 && response.statusCode != 200) {
      throw _buildException(
        response,
        fallback: 'Неуспешно изтриване на коментара.',
      );
    }
  }

  // --- MEDIA ---

  Future<PresignMediaResponse> presignMedia({
    required String fileName,
    String contentType = 'image/jpeg',
    int sizeBytes = 1024000,
    String category = 'posts',
  }) async {
    if (_isDemoMode) {
      final safeName = Uri.encodeComponent(fileName);
      return PresignMediaResponse(
        uploadUrl: 'https://cdn.pwrzone.local/upload/$safeName',
        publicUrl: 'https://cdn.pwrzone.local/media/$category/$safeName',
        expiresAtUtc: DateTime.now().add(const Duration(minutes: 15)),
      );
    }

    final response = await _execute(
      () => http.post(
        _uri(ApiConstants.mediaPresign),
        headers: _headers(),
        body: jsonEncode({
          'fileName': fileName,
          'contentType': contentType,
          'sizeBytes': sizeBytes,
          'category': category,
        }),
      ),
    );
    if (response.statusCode == 200) {
      return PresignMediaResponse.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    throw _buildException(
      response,
      fallback: 'Неуспешно генериране на линк за качване.',
    );
  }

  // --- NOTIFICATIONS & WIND ALERTS ---

  Future<List<AppNotification>> getNotifications() async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return List.from(DemoStore.instance.notifications);
    }

    try {
      final response = await _execute(
        () => http.get(_uri(ApiConstants.notifications), headers: _headers()),
      );
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list
            .whereType<Map<String, dynamic>>()
            .map(AppNotification.fromJson)
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> markAllNotificationsRead() async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      for (final n in DemoStore.instance.notifications) {
        n.isRead = true;
      }
      return;
    }

    final response = await _execute(
      () => http.post(
        _uri(ApiConstants.notificationsReadAll),
        headers: _headers(),
      ),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw _buildException(
        response,
        fallback: 'Грешка при маркиране на известията.',
      );
    }
  }

  Future<void> setWindAlert(
    String spotId, {
    double minWindKnots = 16.0,
    required bool enabled,
  }) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      if (enabled) {
        DemoStore.instance.windAlertSpotIds.add(spotId);
      } else {
        DemoStore.instance.windAlertSpotIds.remove(spotId);
      }
      return;
    }

    final response = await _execute(
      () => http.put(
        _uri(ApiConstants.windAlert(spotId)),
        headers: _headers(),
        body: jsonEncode({
          'minWindKnots': minWindKnots,
          'enabled': enabled,
        }),
      ),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw _buildException(
        response,
        fallback: 'Грешка при настройка на вятърно известие.',
      );
    }
  }

  // --- CLUBS ---

  Future<SpotClub?> getClubBySpot(String spotId) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return DemoStore.instance.clubsBySpotId[spotId];
    }

    try {
      final response = await _execute(
        () => http.get(
          _uri(ApiConstants.clubBySpot(spotId)),
          headers: _headers(),
        ),
      );
      if (response.statusCode == 200) {
        return SpotClub.fromJson(
          jsonDecode(response.body) as Map<String, dynamic>,
        );
      }
      if (response.statusCode == 404) {
        return null;
      }
      throw _buildException(
        response,
        fallback: 'Грешка при зареждане на клуба.',
      );
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        DemoStore.instance.ensureInitialized();
        return DemoStore.instance.clubsBySpotId[spotId];
      }
      rethrow;
    }
  }

  Future<List<SpotClub>> getMyClubs() async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return DemoStore.instance.clubsBySpotId.values
          .where(
            (c) => c.isApprovedMember || c.isPendingMember,
          )
          .toList();
    }

    try {
      final response = await _execute(
        () => http.get(_uri(ApiConstants.myClubs), headers: _headers()),
      );
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list
            .whereType<Map<String, dynamic>>()
            .map(SpotClub.fromJson)
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<SpotClub> createClub({
    required String spotId,
    required String name,
    String? description,
    String? contactInfo,
    String accessMode = 'Open',
  }) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      final spot = DemoStore.instance.spots.firstWhere(
        (s) => s.id == spotId,
        orElse: () => DemoStore.instance.spots.first,
      );
      final club = SpotClub(
        id: 'club-${DateTime.now().millisecondsSinceEpoch}',
        spotId: spot.id,
        spotName: spot.name,
        name: name,
        description: description ?? '',
        contactInfo: contactInfo,
        accessMode: accessMode,
        inviteCode:
            'PZ-${(1000 + DateTime.now().millisecond % 8999).toString()}',
        verified: true,
        membersCount: 1,
        currentUserMembershipStatus: 'Approved',
        currentUserRole: 'Admin',
      );
      DemoStore.instance.clubsBySpotId[spotId] = club;
      return club;
    }

    final response = await _execute(
      () => http.post(
        _uri(ApiConstants.clubs),
        headers: _headers(),
        body: jsonEncode({
          'spotId': spotId,
          'name': name,
          'description': description,
          'contactInfo': contactInfo,
          'accessMode': accessMode,
        }),
      ),
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return SpotClub.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    throw _buildException(response, fallback: 'Грешка при регистрация на клуб.');
  }

  Future<({String status, String role, int membersCount})> joinClub(
    String clubId,
  ) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      for (final entry in DemoStore.instance.clubsBySpotId.entries) {
        if (entry.value.id == clubId) {
          final club = entry.value;
          final nextStatus = club.isOpenAccess ? 'Approved' : 'Pending';
          final nextCount =
              club.isOpenAccess ? club.membersCount + 1 : club.membersCount;
          DemoStore.instance.clubsBySpotId[entry.key] = club.copyWith(
            currentUserMembershipStatus: nextStatus,
            currentUserRole: club.isOpenAccess ? 'Member' : 'None',
            membersCount: nextCount,
          );
          return (
            status: nextStatus,
            role: club.isOpenAccess ? 'Member' : 'None',
            membersCount: nextCount,
          );
        }
      }
      return (status: 'Approved', role: 'Member', membersCount: 1);
    }

    final response = await _execute(
      () => http.post(_uri(ApiConstants.clubJoin(clubId)), headers: _headers()),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return (
        status: (data['status'] ?? 'Pending').toString(),
        role: (data['role'] ?? 'Member').toString(),
        membersCount: (data['membersCount'] as num?)?.toInt() ?? 0,
      );
    }
    throw _buildException(
      response,
      fallback: 'Неуспешна заявка за членство.',
    );
  }

  Future<List<ClubMemberRequest>> getClubRequests(String clubId) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return List.from(DemoStore.instance.requestsByClubId[clubId] ?? []);
    }

    final response = await _execute(
      () =>
          http.get(_uri(ApiConstants.clubRequests(clubId)), headers: _headers()),
    );
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(ClubMemberRequest.fromJson)
          .toList();
    }
    throw _buildException(response, fallback: 'Грешка при заявките.');
  }

  Future<void> decideClubRequest(
    String clubId,
    String userId, {
    required bool approve,
  }) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      DemoStore.instance.requestsByClubId[clubId]?.removeWhere(
        (r) => r.userId == userId,
      );
      if (approve) {
        for (final entry in DemoStore.instance.clubsBySpotId.entries) {
          if (entry.value.id == clubId) {
            DemoStore.instance.clubsBySpotId[entry.key] = entry.value.copyWith(
              membersCount: entry.value.membersCount + 1,
              pendingRequestsCount:
                  (entry.value.pendingRequestsCount - 1).clamp(0, 999),
            );
          }
        }
      }
      return;
    }

    final response = await _execute(
      () => http.put(
        _uri(ApiConstants.clubRequestDecision(clubId, userId)),
        headers: _headers(),
        body: jsonEncode({'approve': approve}),
      ),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw _buildException(response, fallback: 'Грешка при обработка.');
    }
  }

  Future<void> updateClubMode(String clubId, String accessMode) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      for (final entry in DemoStore.instance.clubsBySpotId.entries) {
        if (entry.value.id == clubId) {
          DemoStore.instance.clubsBySpotId[entry.key] = entry.value.copyWith(
            accessMode: accessMode,
          );
        }
      }
      return;
    }

    final response = await _execute(
      () => http.put(
        _uri(ApiConstants.clubMode(clubId)),
        headers: _headers(),
        body: jsonEncode({'accessMode': accessMode}),
      ),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw _buildException(response, fallback: 'Грешка при смяна на режима.');
    }
  }

  Future<List<ClubAnnouncement>> getClubAnnouncements(String clubId) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return List.from(DemoStore.instance.announcementsByClubId[clubId] ?? []);
    }

    final response = await _execute(
      () => http.get(
        _uri(ApiConstants.clubAnnouncements(clubId)),
        headers: _headers(requiresAuth: false),
      ),
    );
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(ClubAnnouncement.fromJson)
          .toList();
    }
    throw _buildException(response, fallback: 'Грешка при обявите.');
  }

  Future<ClubAnnouncement> postClubAnnouncement(
    String clubId,
    String content,
  ) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      final item = ClubAnnouncement(
        id: 'ann-${DateTime.now().millisecondsSinceEpoch}',
        clubId: clubId,
        authorId: DemoStore.instance.demoUser.id,
        authorName: DemoStore.instance.demoUser.fullName,
        content: content,
        createdAtUtc: DateTime.now(),
      );
      DemoStore.instance.announcementsByClubId
          .putIfAbsent(clubId, () => [])
          .insert(0, item);
      return item;
    }

    final response = await _execute(
      () => http.post(
        _uri(ApiConstants.clubAnnouncements(clubId)),
        headers: _headers(),
        body: jsonEncode({'content': content}),
      ),
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return ClubAnnouncement.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    throw _buildException(response, fallback: 'Грешка при публикуване на обява.');
  }

  // --- CHATS ---

  Future<List<ChatMessage>> getCountryChat(
    String country, {
    int limit = 50,
  }) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return List.from(DemoStore.instance.countryChats[country] ?? []);
    }

    try {
      final response = await _execute(
        () => http.get(
          _uri(ApiConstants.countryChat(country), {'limit': '$limit'}),
          headers: _headers(requiresAuth: false),
        ),
      );
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list
            .whereType<Map<String, dynamic>>()
            .map(ChatMessage.fromJson)
            .toList();
      }
      throw _buildException(response, fallback: 'Грешка при зареждане на чата.');
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        DemoStore.instance.ensureInitialized();
        return List.from(DemoStore.instance.countryChats[country] ?? []);
      }
      rethrow;
    }
  }

  Future<ChatMessage> sendCountryMessage(
    String country,
    String content, {
    String? mediaUrl,
  }) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      final msg = ChatMessage(
        id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
        channelType: 'Country',
        channelKey: country,
        senderId: DemoStore.instance.demoUser.id,
        senderName: DemoStore.instance.demoUser.fullName,
        content: content,
        mediaUrl: mediaUrl,
        createdAtUtc: DateTime.now(),
      );
      DemoStore.instance.countryChats
          .putIfAbsent(country, () => [])
          .add(msg);
      return msg;
    }

    final response = await _execute(
      () => http.post(
        _uri(ApiConstants.countryChat(country)),
        headers: _headers(),
        body: jsonEncode({
          'content': content,
          if (mediaUrl != null && mediaUrl.isNotEmpty) 'mediaUrl': mediaUrl,
        }),
      ),
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return ChatMessage.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    throw _buildException(response, fallback: 'Грешка при изпращане.');
  }

  Future<List<ChatMessage>> getClubChat(String clubId, {int limit = 50}) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return List.from(DemoStore.instance.clubChats[clubId] ?? []);
    }

    final response = await _execute(
      () => http.get(
        _uri(ApiConstants.clubChat(clubId), {'limit': '$limit'}),
        headers: _headers(),
      ),
    );
    if (response.statusCode == 200) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(ChatMessage.fromJson)
          .toList();
    }
    throw _buildException(
      response,
      fallback: 'Достъпът до клубния чат е само за одобрени членове.',
    );
  }

  Future<ChatMessage> sendClubMessage(
    String clubId,
    String content, {
    String? mediaUrl,
  }) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      final msg = ChatMessage(
        id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
        channelType: 'Club',
        channelKey: clubId,
        clubId: clubId,
        senderId: DemoStore.instance.demoUser.id,
        senderName: DemoStore.instance.demoUser.fullName,
        content: content,
        mediaUrl: mediaUrl,
        createdAtUtc: DateTime.now(),
      );
      DemoStore.instance.clubChats.putIfAbsent(clubId, () => []).add(msg);
      return msg;
    }

    final response = await _execute(
      () => http.post(
        _uri(ApiConstants.clubChat(clubId)),
        headers: _headers(),
        body: jsonEncode({
          'content': content,
          if (mediaUrl != null && mediaUrl.isNotEmpty) 'mediaUrl': mediaUrl,
        }),
      ),
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return ChatMessage.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    throw _buildException(response, fallback: 'Грешка при изпращане в чата.');
  }

  // --- MARKETPLACE LISTINGS ---

  Future<List<MarketplaceListing>> getListings({
    String? category,
    String? condition,
    String? search,
    bool onlySaved = false,
  }) async {
    if (_isDemoMode) {
      return _filterDemoListings(
        category: category,
        condition: condition,
        search: search,
        onlySaved: onlySaved,
      );
    }

    final query = <String, String>{};
    if (category != null && category.isNotEmpty && category != 'Всички') {
      query['category'] = category;
    }
    if (condition != null &&
        condition.isNotEmpty &&
        condition != 'Всички' &&
        condition != 'Употребявано') {
      query['condition'] = condition;
    }
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    if (onlySaved) {
      query['onlySaved'] = 'true';
    }

    try {
      final response = await _execute(
        () => http.get(_uri(ApiConstants.listings, query), headers: _headers()),
      );
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        var items = list
            .whereType<Map<String, dynamic>>()
            .map(MarketplaceListing.fromJson)
            .toList();
        if (condition == 'Употребявано') {
          items = items
              .where((item) => item.condition.toLowerCase() != 'ново')
              .toList();
        }
        return items;
      }
      throw _buildException(
        response,
        fallback: 'Грешка при зареждане на обявите.',
      );
    } on ApiException catch (e) {
      if (e.isNetworkError) {
        return _filterDemoListings(
          category: category,
          condition: condition,
          search: search,
          onlySaved: onlySaved,
        );
      }
      rethrow;
    }
  }

  List<MarketplaceListing> _filterDemoListings({
    String? category,
    String? condition,
    String? search,
    bool onlySaved = false,
  }) {
    DemoStore.instance.ensureInitialized();
    return DemoStore.instance.listings.where((item) {
      if (onlySaved && !item.isSavedByCurrentUser) return false;
      if (category != null &&
          category.isNotEmpty &&
          category != 'Всички' &&
          item.category != category) {
        return false;
      }
      if (condition != null && condition.isNotEmpty && condition != 'Всички') {
        if (condition == 'Употребявано') {
          if (item.condition.toLowerCase() == 'ново') return false;
        } else if (item.condition != condition) {
          return false;
        }
      }
      if (search != null && search.trim().isNotEmpty) {
        final q = search.trim().toLowerCase();
        final match = item.title.toLowerCase().contains(q) ||
            item.location.toLowerCase().contains(q) ||
            item.description.toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  Future<MarketplaceListing> getListing(String id) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return DemoStore.instance.listings.firstWhere((l) => l.id == id);
    }

    final response = await _execute(
      () => http.get(_uri(ApiConstants.listingById(id)), headers: _headers()),
    );
    if (response.statusCode == 200) {
      return MarketplaceListing.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    throw _buildException(response, fallback: 'Обявата не е намерена.');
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
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      final created = MarketplaceListing(
        id: 'list-${DateTime.now().millisecondsSinceEpoch}',
        sellerId: DemoStore.instance.demoUser.id,
        sellerName: DemoStore.instance.demoUser.fullName,
        sellerUsername: DemoStore.instance.demoUser.username,
        sellerClubName: 'Gradina Kite Club',
        title: title,
        category: category,
        condition: condition,
        priceBgn: priceBgn,
        priceEur: (priceBgn / 1.95583).roundToDouble(),
        year: year,
        size: size,
        location: location,
        description: description,
        imageUrls: imageUrls ?? const [],
      );
      DemoStore.instance.listings.insert(0, created);
      return created;
    }

    final response = await _execute(
      () => http.post(
        _uri(ApiConstants.listings),
        headers: _headers(),
        body: jsonEncode({
          'title': title,
          'category': category,
          'condition': condition,
          'priceBgn': priceBgn,
          'year': year,
          'size': size,
          'location': location,
          'description': description,
          if (imageUrls != null && imageUrls.isNotEmpty) 'imageUrls': imageUrls,
        }),
      ),
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return MarketplaceListing.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    throw _buildException(response, fallback: 'Грешка при създаване на обява.');
  }

  Future<bool> toggleListingSold(String id, {bool? isSold}) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      final idx = DemoStore.instance.listings.indexWhere((l) => l.id == id);
      if (idx >= 0) {
        DemoStore.instance.listings[idx].isSold =
            isSold ?? !DemoStore.instance.listings[idx].isSold;
        return DemoStore.instance.listings[idx].isSold;
      }
      return true;
    }

    final response = await _execute(
      () => http.put(
        _uri(ApiConstants.listingSold(id)),
        headers: _headers(),
        body: jsonEncode({'isSold': isSold}),
      ),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['isSold'] as bool? ?? true;
    }
    throw _buildException(response, fallback: 'Грешка при промяна на статуса.');
  }

  Future<void> deleteListing(String id) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      DemoStore.instance.listings.removeWhere((l) => l.id == id);
      return;
    }

    final response = await _execute(
      () => http.delete(_uri(ApiConstants.listingById(id)), headers: _headers()),
    );
    if (response.statusCode != 204 && response.statusCode != 200) {
      throw _buildException(response, fallback: 'Неуспешно изтриване.');
    }
  }

  Future<bool> toggleSaveListing(String id) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      final idx = DemoStore.instance.listings.indexWhere((l) => l.id == id);
      if (idx >= 0) {
        DemoStore.instance.listings[idx].isSavedByCurrentUser =
            !DemoStore.instance.listings[idx].isSavedByCurrentUser;
        return DemoStore.instance.listings[idx].isSavedByCurrentUser;
      }
      return false;
    }

    final response = await _execute(
      () => http.post(_uri(ApiConstants.listingSave(id)), headers: _headers()),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['isSaved'] as bool? ?? false;
    }
    throw _buildException(response, fallback: 'Грешка при запазване.');
  }

  Future<ListingInquiry> sendListingInquiry(String id, String message) async {
    if (_isDemoMode) {
      DemoStore.instance.ensureInitialized();
      return ListingInquiry(
        id: 'inq-${DateTime.now().millisecondsSinceEpoch}',
        listingId: id,
        senderId: DemoStore.instance.demoUser.id,
        senderName: DemoStore.instance.demoUser.fullName,
        message: message,
        createdAtUtc: DateTime.now(),
      );
    }

    final response = await _execute(
      () => http.post(
        _uri(ApiConstants.listingInquiries(id)),
        headers: _headers(),
        body: jsonEncode({'message': message}),
      ),
    );
    if (response.statusCode == 201 || response.statusCode == 200) {
      return ListingInquiry.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }
    throw _buildException(
      response,
      fallback: 'Грешка при изпращане на запитване.',
    );
  }
}
