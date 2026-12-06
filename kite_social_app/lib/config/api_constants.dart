import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

/// API endpoint definitions and runtime environment base URL resolution.
class ApiConstants {
  ApiConstants._();

  static const String _envApiUrl = String.fromEnvironment('API_URL');

  static String get baseUrl {
    if (_envApiUrl.isNotEmpty) {
      return _envApiUrl.endsWith('/')
          ? _envApiUrl.substring(0, _envApiUrl.length - 1)
          : _envApiUrl;
    }
    if (kIsWeb) {
      return 'http://localhost:5067';
    }
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:5067';
    }
    return 'http://localhost:5067';
  }

  // Health
  static const String health = '/healthz';

  // Auth
  static const String login = '/api/auth/login';
  static const String register = '/api/auth/register';
  static const String currentUser = '/api/auth/me';
  static const String refresh = '/api/auth/refresh';
  static const String revoke = '/api/auth/revoke';
  static const String forgotPassword = '/api/auth/forgot-password';
  static const String resetPassword = '/api/auth/reset-password';
  static const String externalGoogle = '/api/auth/external/google';
  static const String externalApple = '/api/auth/external/apple';

  // Users
  static const String users = '/api/users';
  static const String updateProfile = '/api/users/me';
  static const String searchUsers = '/api/users/search';
  static String userById(String id) => '$users/$id';
  static String userFollow(String id) => '$users/$id/follow';
  static String userFollowers(String id) => '$users/$id/followers';
  static String userFollowing(String id) => '$users/$id/following';

  // Spots
  static const String spots = '/api/spots';
  static String spotById(String id) => '$spots/$id';
  static String spotSessions(String id) => '$spots/$id/sessions';

  // Wind & VTMIS
  static const String windVtmis = '/api/wind/vtmis';
  static const String windVtmisRefresh = '/api/wind/vtmis/refresh';
  static String spotForecast(String spotId) => '/api/wind/spots/$spotId/forecast';

  // Sessions
  static const String sessions = '/api/sessions';
  static const String mySessions = '/api/sessions/my';
  static const String sessionStats = '/api/sessions/stats';
  static String sessionById(String id) => '$sessions/$id';

  // Posts & Comments
  static const String posts = '/api/posts';
  static String postById(String id) => '$posts/$id';
  static String postLike(String id) => '$posts/$id/like';
  static String postComments(String id) => '$posts/$id/comments';
  static String postCommentById(String postId, String commentId) =>
      '$posts/$postId/comments/$commentId';

  // Media
  static const String mediaPresign = '/api/media/presign';

  // Notifications & Wind Alerts
  static const String notifications = '/api/notifications';
  static const String notificationsReadAll = '/api/notifications/read-all';
  static String windAlert(String spotId) =>
      '/api/notifications/wind-alerts/$spotId';
  static const String deviceToken = '/api/devices/token';

  // Clubs
  static const String clubs = '/api/clubs';
  static const String myClubs = '/api/clubs/my';
  static String clubBySpot(String spotId) => '$clubs/by-spot/$spotId';
  static String clubJoin(String clubId) => '$clubs/$clubId/join';
  static String clubRequests(String clubId) => '$clubs/$clubId/requests';
  static String clubRequestDecision(String clubId, String userId) =>
      '$clubs/$clubId/requests/$userId';
  static String clubMode(String clubId) => '$clubs/$clubId/mode';
  static String clubAnnouncements(String clubId) =>
      '$clubs/$clubId/announcements';

  // Chats
  static const String chats = '/api/chats';
  static String countryChat(String country) =>
      '$chats/country/${Uri.encodeComponent(country)}';
  static String clubChat(String clubId) => '$chats/club/$clubId';

  // Marketplace Listings
  static const String listings = '/api/listings';
  static String listingById(String id) => '$listings/$id';
  static String listingSave(String id) => '$listings/$id/save';
  static String listingSold(String id) => '$listings/$id/sold';
  static String listingInquiries(String id) => '$listings/$id/inquiries';
}
