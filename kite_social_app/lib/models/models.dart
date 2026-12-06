int _parseEnumInt(
  dynamic value,
  Map<String, int> nameToInt,
  int fallback,
) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    final trimmed = value.trim();
    final asInt = int.tryParse(trimmed);
    if (asInt != null) return asInt;
    final matched = nameToInt[trimmed.toLowerCase()];
    if (matched != null) return matched;
  }
  return fallback;
}

String _parseEnumString(
  dynamic value,
  List<String> orderedNames,
  String fallback,
) {
  if (value is String && value.trim().isNotEmpty) {
    final trimmed = value.trim();
    final asInt = int.tryParse(trimmed);
    if (asInt != null && asInt >= 0 && asInt < orderedNames.length) {
      return orderedNames[asInt];
    }
    return trimmed;
  }
  if (value is int && value >= 0 && value < orderedNames.length) {
    return orderedNames[value];
  }
  if (value is num) {
    final idx = value.toInt();
    if (idx >= 0 && idx < orderedNames.length) {
      return orderedNames[idx];
    }
  }
  return fallback;
}

DateTime _parseDateTime(dynamic value) {
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value)?.toLocal() ?? DateTime.now();
  }
  return DateTime.now();
}

/// SkillLevel constants matching backend enum (1..4).
class SkillLevelInfo {
  static const int beginner = 1;
  static const int intermediate = 2;
  static const int advanced = 3;
  static const int pro = 4;

  static const Map<int, String> labels = {
    beginner: 'Начинаещ',
    intermediate: 'Средно ниво',
    advanced: 'Напреднал',
    pro: 'Профи',
  };

  static const Map<String, int> _nameMap = {
    'beginner': beginner,
    'intermediate': intermediate,
    'advanced': advanced,
    'pro': pro,
  };

  static int parse(dynamic value) => _parseEnumInt(value, _nameMap, beginner);
  static String label(int level) => labels[level] ?? 'Начинаещ';
}

/// WaterType constants matching backend enum (1..4).
class WaterTypeInfo {
  static const int flat = 1;
  static const int chop = 2;
  static const int waves = 3;
  static const int mixed = 4;

  static const Map<int, String> labels = {
    flat: 'Flat',
    chop: 'Chop',
    waves: 'Waves',
    mixed: 'Mixed',
  };

  static const Map<String, int> _nameMap = {
    'flat': flat,
    'chop': chop,
    'waves': waves,
    'mixed': mixed,
  };

  static int parse(dynamic value) => _parseEnumInt(value, _nameMap, flat);
  static String label(int type) => labels[type] ?? 'Mixed';
}

/// BoardType constants matching backend enum (1..4).
class BoardTypeInfo {
  static const int twinTip = 1;
  static const int surfboard = 2;
  static const int hydrofoil = 3;
  static const int wingFoil = 4;

  static const Map<int, String> labels = {
    twinTip: 'TwinTip',
    surfboard: 'Surfboard',
    hydrofoil: 'Hydrofoil',
    wingFoil: 'WingFoil',
  };

  static const Map<String, int> _nameMap = {
    'twintip': twinTip,
    'surfboard': surfboard,
    'hydrofoil': hydrofoil,
    'foil': hydrofoil,
    'wingfoil': wingFoil,
  };

  static int parse(dynamic value) => _parseEnumInt(value, _nameMap, twinTip);
  static String label(int type) => labels[type] ?? 'TwinTip';
}

class User {
  final String id;
  final String username;
  final String email;
  final String fullName;
  final int skillLevel;
  final String? bio;
  final String? avatarUrl;
  final String? homeSpotId;
  final String? homeSpotName;
  final List<int> kites;
  final String badgeType; // none | pro | club
  final double locationLat;
  final double locationLon;
  final String locationName;
  final DateTime createdAtUtc;

  User({
    required this.id,
    required this.username,
    required this.email,
    required this.fullName,
    required this.skillLevel,
    this.bio,
    this.avatarUrl,
    this.homeSpotId,
    this.homeSpotName,
    this.kites = const [9, 12],
    this.badgeType = 'none',
    this.locationLat = 42.50,
    this.locationLon = 27.47,
    this.locationName = 'Бургас',
    DateTime? createdAtUtc,
  }) : createdAtUtc = createdAtUtc ?? DateTime.now();

  String get skillLevelDisplay => SkillLevelInfo.label(skillLevel);

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (fullName.trim().isNotEmpty) {
      return fullName.trim().substring(0, fullName.trim().length >= 2 ? 2 : 1).toUpperCase();
    }
    return 'PZ';
  }

  User copyWith({
    String? fullName,
    int? skillLevel,
    String? bio,
    String? avatarUrl,
    String? homeSpotId,
    String? homeSpotName,
    List<int>? kites,
    String? badgeType,
    double? locationLat,
    double? locationLon,
    String? locationName,
  }) {
    return User(
      id: id,
      username: username,
      email: email,
      fullName: fullName ?? this.fullName,
      skillLevel: skillLevel ?? this.skillLevel,
      bio: bio ?? this.bio,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      homeSpotId: homeSpotId ?? this.homeSpotId,
      homeSpotName: homeSpotName ?? this.homeSpotName,
      kites: kites ?? this.kites,
      badgeType: badgeType ?? this.badgeType,
      locationLat: locationLat ?? this.locationLat,
      locationLon: locationLon ?? this.locationLon,
      locationName: locationName ?? this.locationName,
      createdAtUtc: createdAtUtc,
    );
  }

  factory User.fromJson(Map<String, dynamic> json) {
    final rawKites = json['kites'] as List<dynamic>?;
    final parsedKites = rawKites
            ?.whereType<num>()
            .map((e) => e.toInt())
            .where((e) => e > 0)
            .toList() ??
        const [9, 12];
    return User(
      id: (json['id'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['fullName'] ?? json['username'] ?? '').toString(),
      skillLevel: SkillLevelInfo.parse(json['skillLevel']),
      bio: json['bio'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      homeSpotId: json['homeSpotId']?.toString(),
      homeSpotName: json['homeSpotName'] as String?,
      kites: parsedKites.isNotEmpty ? parsedKites : const [9, 12],
      badgeType: (json['badgeType'] as String?) ?? 'none',
      locationLat: (json['locationLat'] as num?)?.toDouble() ?? 42.50,
      locationLon: (json['locationLon'] as num?)?.toDouble() ?? 27.47,
      locationName: (json['locationName'] as String?) ?? 'Бургас',
      createdAtUtc: _parseDateTime(json['createdAtUtc']),
    );
  }
}

class PublicUserProfile {
  final String id;
  final String username;
  final String fullName;
  final String? bio;
  final String? avatarUrl;
  final int skillLevel;
  final String? homeSpotId;
  final String? homeSpotName;
  final int followersCount;
  final int followingCount;
  final int sessionsCount;
  final double? maxJumpHeightRecord;
  final bool isFollowedByCurrentUser;
  final DateTime createdAtUtc;

  PublicUserProfile({
    required this.id,
    required this.username,
    required this.fullName,
    this.bio,
    this.avatarUrl,
    required this.skillLevel,
    this.homeSpotId,
    this.homeSpotName,
    required this.followersCount,
    required this.followingCount,
    required this.sessionsCount,
    this.maxJumpHeightRecord,
    required this.isFollowedByCurrentUser,
    required this.createdAtUtc,
  });

  String get skillLevelDisplay => SkillLevelInfo.label(skillLevel);

  PublicUserProfile copyWith({
    int? followersCount,
    bool? isFollowedByCurrentUser,
  }) {
    return PublicUserProfile(
      id: id,
      username: username,
      fullName: fullName,
      bio: bio,
      avatarUrl: avatarUrl,
      skillLevel: skillLevel,
      homeSpotId: homeSpotId,
      homeSpotName: homeSpotName,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount,
      sessionsCount: sessionsCount,
      maxJumpHeightRecord: maxJumpHeightRecord,
      isFollowedByCurrentUser:
          isFollowedByCurrentUser ?? this.isFollowedByCurrentUser,
      createdAtUtc: createdAtUtc,
    );
  }

  factory PublicUserProfile.fromJson(Map<String, dynamic> json) {
    return PublicUserProfile(
      id: (json['id'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      fullName: (json['fullName'] ?? json['username'] ?? '').toString(),
      bio: json['bio'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      skillLevel: SkillLevelInfo.parse(json['skillLevel']),
      homeSpotId: json['homeSpotId']?.toString(),
      homeSpotName: json['homeSpotName'] as String?,
      followersCount: (json['followersCount'] as num?)?.toInt() ?? 0,
      followingCount: (json['followingCount'] as num?)?.toInt() ?? 0,
      sessionsCount: (json['sessionsCount'] as num?)?.toInt() ?? 0,
      maxJumpHeightRecord: (json['maxJumpHeightRecord'] as num?)?.toDouble(),
      isFollowedByCurrentUser:
          json['isFollowedByCurrentUser'] as bool? ?? false,
      createdAtUtc: _parseDateTime(json['createdAtUtc']),
    );
  }
}

class UserSummary {
  final String id;
  final String username;
  final String fullName;
  final String? avatarUrl;
  final int skillLevel;
  final String? homeSpotName;
  final bool isFollowedByCurrentUser;

  UserSummary({
    required this.id,
    required this.username,
    required this.fullName,
    this.avatarUrl,
    required this.skillLevel,
    this.homeSpotName,
    this.isFollowedByCurrentUser = false,
  });

  factory UserSummary.fromJson(Map<String, dynamic> json) {
    return UserSummary(
      id: (json['id'] ?? json['userId'] ?? '').toString(),
      username: (json['username'] ?? json['userName'] ?? '').toString(),
      fullName: (json['fullName'] ?? json['username'] ?? '').toString(),
      avatarUrl: json['avatarUrl'] as String?,
      skillLevel: SkillLevelInfo.parse(json['skillLevel']),
      homeSpotName: json['homeSpotName'] as String?,
      isFollowedByCurrentUser:
          json['isFollowedByCurrentUser'] as bool? ?? false,
    );
  }
}

class VtmisStation {
  final String id;
  final String station;
  final double kts;
  final double ms;
  final double gustKts;
  final String direction;
  final int flowDeg;
  final int headingDeg;
  final double temperatureC;
  final int pressureHpa;
  final String updatedAt;
  final DateTime updatedAtUtc;
  final String source;

  const VtmisStation({
    required this.id,
    required this.station,
    required this.kts,
    required this.ms,
    required this.gustKts,
    required this.direction,
    required this.flowDeg,
    required this.headingDeg,
    required this.temperatureC,
    required this.pressureHpa,
    required this.updatedAt,
    required this.updatedAtUtc,
    this.source = 'VTMIS 1-min',
  });

  factory VtmisStation.fromJson(Map<String, dynamic> json) {
    return VtmisStation(
      id: (json['id'] ?? '').toString(),
      station: (json['station'] ?? '').toString(),
      kts: (json['kts'] as num?)?.toDouble() ?? 0.0,
      ms: (json['ms'] as num?)?.toDouble() ?? 0.0,
      gustKts: (json['gustKts'] as num?)?.toDouble() ?? 0.0,
      direction: (json['direction'] ?? 'NE').toString(),
      flowDeg: (json['flowDeg'] as num?)?.toInt() ?? 225,
      headingDeg: (json['headingDeg'] as num?)?.toInt() ?? 45,
      temperatureC: (json['temperatureC'] as num?)?.toDouble() ?? 22.0,
      pressureHpa: (json['pressureHpa'] as num?)?.toInt() ?? 1015,
      updatedAt: (json['updatedAt'] ?? '11:39').toString(),
      updatedAtUtc: _parseDateTime(json['updatedAtUtc']),
      source: (json['source'] ?? 'VTMIS 1-min').toString(),
    );
  }
}

class HourlyWindSlot {
  final String hourLabel;
  final int kts;
  final int gustKts;
  final String dir;
  final double flowDeg;
  final String waveMeters;
  final int temperatureC;

  const HourlyWindSlot({
    required this.hourLabel,
    required this.kts,
    required this.gustKts,
    required this.dir,
    required this.flowDeg,
    required this.waveMeters,
    required this.temperatureC,
  });

  factory HourlyWindSlot.fromJson(Map<String, dynamic> json) {
    return HourlyWindSlot(
      hourLabel: (json['hourLabel'] ?? json['h'] ?? '').toString(),
      kts: (json['kts'] as num?)?.toInt() ?? 0,
      gustKts: (json['gustKts'] as num?)?.toInt() ?? (json['gust'] as num?)?.toInt() ?? 0,
      dir: (json['direction'] ?? json['dir'] ?? 'NE').toString(),
      flowDeg: (json['flowDeg'] as num?)?.toDouble() ?? (json['deg'] as num?)?.toDouble() ?? 225.0,
      waveMeters: (json['waveMeters'] ?? json['wave'] ?? '0.5').toString(),
      temperatureC: (json['temperatureC'] as num?)?.toInt() ?? (json['temp'] as num?)?.toInt() ?? 21,
    );
  }
}

class DailyWindForecast {
  final String label;
  final List<HourlyWindSlot> slots;

  const DailyWindForecast({
    required this.label,
    required this.slots,
  });

  factory DailyWindForecast.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['slots'] as List<dynamic>? ?? const [];
    return DailyWindForecast(
      label: (json['label'] ?? 'Днес').toString(),
      slots: rawSlots
          .whereType<Map<String, dynamic>>()
          .map(HourlyWindSlot.fromJson)
          .toList(),
    );
  }
}

class SpotForecast {
  final String spotId;
  final String waterTempC;
  final VtmisStation? liveStation;
  final List<DailyWindForecast> days;
  final String source;
  final bool isInland;

  const SpotForecast({
    required this.spotId,
    required this.waterTempC,
    this.liveStation,
    required this.days,
    this.source = 'Open-Meteo ICON-EU',
    this.isInland = false,
  });

  factory SpotForecast.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'] as List<dynamic>? ?? const [];
    return SpotForecast(
      spotId: (json['spotId'] ?? '').toString(),
      waterTempC: (json['waterTempC'] ?? json['waterTemp'] ?? '20°').toString(),
      liveStation: json['liveStation'] is Map<String, dynamic>
          ? VtmisStation.fromJson(json['liveStation'] as Map<String, dynamic>)
          : null,
      days: rawDays
          .whereType<Map<String, dynamic>>()
          .map(DailyWindForecast.fromJson)
          .toList(),
      source: (json['source'] ?? 'Open-Meteo ICON-EU').toString(),
    );
  }
}

class Spot {
  final String id;
  final String name;
  final String shortName;
  final String country;
  final String? region;
  final double? latitude;
  final double? longitude;
  final int waterType;
  final String? bestWindDirections;
  final List<String> sports;
  final String? vtmisStationId;
  final String? liveWind;
  final int onWater;
  final SpotForecast? forecast;
  final String? description;
  final String? imageUrl;
  final String? createdById;
  final String? createdByName;
  final int sessionsCount;
  final DateTime createdAtUtc;

  Spot({
    required this.id,
    required this.name,
    String? shortName,
    required this.country,
    this.region,
    this.latitude,
    this.longitude,
    required this.waterType,
    this.bestWindDirections,
    this.sports = const ['Кайт'],
    this.vtmisStationId,
    this.liveWind,
    this.onWater = 0,
    this.forecast,
    this.description,
    this.imageUrl,
    this.createdById,
    this.createdByName,
    this.sessionsCount = 0,
    DateTime? createdAtUtc,
  })  : shortName = (shortName != null && shortName.isNotEmpty) ? shortName : name,
        createdAtUtc = createdAtUtc ?? DateTime.now();

  String get waterTypeDisplay => WaterTypeInfo.label(waterType);

  Spot copyWith({
    int? sessionsCount,
    int? onWater,
    String? liveWind,
    SpotForecast? forecast,
  }) {
    return Spot(
      id: id,
      name: name,
      shortName: shortName,
      country: country,
      region: region,
      latitude: latitude,
      longitude: longitude,
      waterType: waterType,
      bestWindDirections: bestWindDirections,
      sports: sports,
      vtmisStationId: vtmisStationId,
      liveWind: liveWind ?? this.liveWind,
      onWater: onWater ?? this.onWater,
      forecast: forecast ?? this.forecast,
      description: description,
      imageUrl: imageUrl,
      createdById: createdById,
      createdByName: createdByName,
      sessionsCount: sessionsCount ?? this.sessionsCount,
      createdAtUtc: createdAtUtc,
    );
  }

  factory Spot.fromJson(Map<String, dynamic> json) {
    final rawSports = json['sports'] as List<dynamic>?;
    final parsedSports = rawSports
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const ['Кайт'];
    return Spot(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      shortName: json['shortName'] as String?,
      country: (json['country'] ?? '').toString(),
      region: json['region'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      waterType: WaterTypeInfo.parse(json['waterType']),
      bestWindDirections: json['bestWindDirections'] as String?,
      sports: parsedSports.isNotEmpty ? parsedSports : const ['Кайт'],
      vtmisStationId: json['vtmisStationId'] as String?,
      liveWind: json['liveWind'] as String?,
      onWater: (json['onWater'] as num?)?.toInt() ?? 0,
      description: json['description'] as String?,
      imageUrl: json['imageUrl'] as String?,
      createdById: json['createdById']?.toString(),
      createdByName: json['createdByName'] as String?,
      sessionsCount:
          (json['sessionsCount'] as num?)?.toInt() ??
          (json['totalSessionsLogged'] as num?)?.toInt() ??
          0,
      createdAtUtc: _parseDateTime(json['createdAtUtc']),
    );
  }
}

class KiteSession {
  final String id;
  final String userId;
  final String userName;
  final String? userAvatarUrl;
  final String spotId;
  final String spotName;
  final String spotCountry;
  final DateTime sessionDate;
  final int durationMinutes;
  final double windSpeedKnots;
  final double kiteSize;
  final int boardType;
  final double? maxJumpHeightMeters;
  final String? notes;
  final DateTime createdAtUtc;

  KiteSession({
    required this.id,
    this.userId = '',
    this.userName = '',
    this.userAvatarUrl,
    required this.spotId,
    required this.spotName,
    this.spotCountry = '',
    required this.sessionDate,
    required this.durationMinutes,
    required this.windSpeedKnots,
    required this.kiteSize,
    required this.boardType,
    this.maxJumpHeightMeters,
    this.notes,
    DateTime? createdAtUtc,
  }) : createdAtUtc = createdAtUtc ?? DateTime.now();

  String get boardTypeDisplay => BoardTypeInfo.label(boardType);

  factory KiteSession.fromJson(Map<String, dynamic> json) {
    return KiteSession(
      id: (json['id'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      userName: (json['userName'] ?? '').toString(),
      userAvatarUrl: json['userAvatarUrl'] as String?,
      spotId: (json['spotId'] ?? '').toString(),
      spotName: (json['spotName'] ?? 'Unknown Spot').toString(),
      spotCountry: (json['spotCountry'] ?? '').toString(),
      sessionDate: _parseDateTime(json['sessionDate']),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
      windSpeedKnots: (json['windSpeedKnots'] as num?)?.toDouble() ?? 0.0,
      kiteSize: (json['kiteSize'] as num?)?.toDouble() ?? 0.0,
      boardType: BoardTypeInfo.parse(json['boardType']),
      maxJumpHeightMeters: (json['maxJumpHeightMeters'] as num?)?.toDouble(),
      notes: json['notes'] as String?,
      createdAtUtc: _parseDateTime(json['createdAtUtc']),
    );
  }
}

class SessionStats {
  final int totalSessions;
  final int totalMinutesOnWater;
  final double? maxJumpHeightRecord;
  final String? favoriteSpotName;

  const SessionStats({
    this.totalSessions = 0,
    this.totalMinutesOnWater = 0,
    this.maxJumpHeightRecord,
    this.favoriteSpotName,
  });

  double get totalHoursOnWater =>
      double.parse((totalMinutesOnWater / 60.0).toStringAsFixed(1));

  factory SessionStats.fromJson(Map<String, dynamic> json) {
    return SessionStats(
      totalSessions: (json['totalSessions'] as num?)?.toInt() ?? 0,
      totalMinutesOnWater: (json['totalMinutesOnWater'] as num?)?.toInt() ?? 0,
      maxJumpHeightRecord: (json['maxJumpHeightRecord'] as num?)?.toDouble(),
      favoriteSpotName: json['favoriteSpotName'] as String?,
    );
  }
}

class PostMedia {
  final String id;
  final String url;
  final String? thumbnailUrl;
  final String mediaType;
  final int order;

  PostMedia({
    required this.id,
    required this.url,
    this.thumbnailUrl,
    this.mediaType = 'image',
    this.order = 0,
  });

  Map<String, dynamic> toJson() => {
    'url': url,
    'thumbnailUrl': thumbnailUrl,
    'mediaType': mediaType,
    'order': order,
  };

  factory PostMedia.fromJson(Map<String, dynamic> json) {
    return PostMedia(
      id: (json['id'] ?? '').toString(),
      url: (json['url'] ?? '').toString(),
      thumbnailUrl: json['thumbnailUrl'] as String?,
      mediaType: (json['mediaType'] ?? 'image').toString(),
      order: (json['order'] as num?)?.toInt() ?? 0,
    );
  }
}

class ConditionReport {
  final int kts;
  final String dir;
  final double flowDeg;
  final String wave;
  final int ageMin;

  const ConditionReport({
    required this.kts,
    required this.dir,
    required this.flowDeg,
    required this.wave,
    required this.ageMin,
  });

  bool get isStale => ageMin >= 120;
}

class PostQuote {
  final String kind; // post | listing | announcement
  final String refId;
  final String author;
  final String badgeType; // none | pro | club
  final String title;
  final String meta;

  const PostQuote({
    required this.kind,
    required this.refId,
    required this.author,
    this.badgeType = 'none',
    required this.title,
    required this.meta,
  });
}

class PostSessionSummary {
  final int durationMinutes;
  final double kiteSize;
  final String boardLabel;
  final double? jumpHeightMeters;
  final double? windKnots;

  const PostSessionSummary({
    required this.durationMinutes,
    required this.kiteSize,
    required this.boardLabel,
    this.jumpHeightMeters,
    this.windKnots,
  });
}

class Post {
  final String id;
  final String kind; // normal | safety
  final String? expires;
  final String userId;
  final String userName;
  final String? authorFullName;
  final String? userAvatarUrl;
  final String badgeType; // none | pro | club
  final String content;
  final String? mediaUrl;
  final String? mediaCaption;
  final List<PostMedia> mediaItems;
  final String? spotId;
  final String? spotName;
  final String? kiteSessionId;
  final ConditionReport? report;
  final PostQuote? quote;
  final PostSessionSummary? sessionSummary;
  int likesCount;
  int commentsCount;
  int quotesCount;
  bool isLikedByCurrentUser;
  bool isSavedByCurrentUser;
  final DateTime createdAtUtc;

  Post({
    required this.id,
    this.kind = 'normal',
    this.expires,
    required this.userId,
    required this.userName,
    this.authorFullName,
    this.userAvatarUrl,
    this.badgeType = 'none',
    required this.content,
    this.mediaUrl,
    this.mediaCaption,
    this.mediaItems = const [],
    this.spotId,
    this.spotName,
    this.kiteSessionId,
    this.report,
    this.quote,
    this.sessionSummary,
    required this.likesCount,
    required this.commentsCount,
    this.quotesCount = 0,
    required this.isLikedByCurrentUser,
    this.isSavedByCurrentUser = false,
    required this.createdAtUtc,
  });

  String get displayAuthor =>
      (authorFullName != null && authorFullName!.trim().isNotEmpty)
          ? authorFullName!
          : userName;

  String get authorInitials {
    final parts = displayAuthor.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (displayAuthor.trim().isNotEmpty) {
      return displayAuthor
          .trim()
          .substring(0, displayAuthor.trim().length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return 'PZ';
  }

  String? get primaryMediaUrl {
    if (mediaItems.isNotEmpty) return mediaItems.first.url;
    if (mediaUrl != null && mediaUrl!.trim().isNotEmpty) return mediaUrl;
    return null;
  }

  factory Post.fromJson(Map<String, dynamic> json) {
    final rawItems = json['mediaItems'] as List<dynamic>? ?? const [];
    return Post(
      id: (json['id'] ?? '').toString(),
      kind: (json['kind'] as String?) ?? 'normal',
      expires: json['expires'] as String?,
      userId: (json['userId'] ?? '').toString(),
      userName: (json['userName'] ?? 'Kiter').toString(),
      authorFullName: json['authorFullName'] as String?,
      userAvatarUrl: json['userAvatarUrl'] as String?,
      badgeType: (json['badgeType'] as String?) ?? 'none',
      content: (json['content'] ?? '').toString(),
      mediaUrl: json['mediaUrl'] as String?,
      mediaCaption: json['mediaCaption'] as String?,
      mediaItems: rawItems
          .whereType<Map<String, dynamic>>()
          .map(PostMedia.fromJson)
          .toList(),
      spotId: json['spotId']?.toString(),
      spotName: json['spotName'] as String?,
      kiteSessionId: json['kiteSessionId']?.toString(),
      likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
      commentsCount: (json['commentsCount'] as num?)?.toInt() ?? 0,
      quotesCount: (json['quotesCount'] as num?)?.toInt() ?? 0,
      isLikedByCurrentUser: json['isLikedByCurrentUser'] as bool? ?? false,
      isSavedByCurrentUser: json['isSavedByCurrentUser'] as bool? ?? false,
      createdAtUtc: _parseDateTime(json['createdAtUtc']),
    );
  }
}

class Comment {
  final String id;
  final String postId;
  final String userId;
  final String userName;
  final String? authorFullName;
  final String? userAvatarUrl;
  final String badgeType;
  final String content;
  final Comment? followUp;
  final DateTime createdAtUtc;

  Comment({
    required this.id,
    required this.postId,
    required this.userId,
    required this.userName,
    this.authorFullName,
    this.userAvatarUrl,
    this.badgeType = 'none',
    required this.content,
    this.followUp,
    required this.createdAtUtc,
  });

  String get displayAuthor =>
      (authorFullName != null && authorFullName!.trim().isNotEmpty)
          ? authorFullName!
          : userName;

  String get initials {
    final parts = displayAuthor.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return displayAuthor.trim().isNotEmpty
        ? displayAuthor.trim()[0].toUpperCase()
        : 'K';
  }

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      id: (json['id'] ?? '').toString(),
      postId: (json['postId'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      userName: (json['userName'] ?? 'Kiter').toString(),
      authorFullName: json['authorFullName'] as String?,
      userAvatarUrl: json['userAvatarUrl'] as String?,
      badgeType: (json['badgeType'] as String?) ?? 'none',
      content: (json['content'] ?? '').toString(),
      createdAtUtc: _parseDateTime(json['createdAtUtc']),
    );
  }
}

class SpotClub {
  final String id;
  final String spotId;
  final String spotName;
  final String name;
  final String description;
  final String? contactInfo;
  final String accessMode; // Open | ApprovalRequired
  final String? inviteCode;
  final bool verified;
  final int membersCount;
  final int announcementsCount;
  final int pendingRequestsCount;
  final String currentUserMembershipStatus; // None | Pending | Approved | Rejected
  final String currentUserRole; // None | Member | Admin
  final DateTime createdAtUtc;

  SpotClub({
    required this.id,
    required this.spotId,
    this.spotName = '',
    required this.name,
    required this.description,
    this.contactInfo,
    required this.accessMode,
    this.inviteCode,
    this.verified = true,
    this.membersCount = 1,
    this.announcementsCount = 0,
    this.pendingRequestsCount = 0,
    this.currentUserMembershipStatus = 'None',
    this.currentUserRole = 'None',
    DateTime? createdAtUtc,
  }) : createdAtUtc = createdAtUtc ?? DateTime.now();

  bool get isApprovedMember =>
      currentUserMembershipStatus.toLowerCase() == 'approved';
  bool get isPendingMember =>
      currentUserMembershipStatus.toLowerCase() == 'pending';
  bool get isAdmin => currentUserRole.toLowerCase() == 'admin';
  bool get isOpenAccess => accessMode.toLowerCase() == 'open';

  SpotClub copyWith({
    String? accessMode,
    int? membersCount,
    int? announcementsCount,
    int? pendingRequestsCount,
    String? currentUserMembershipStatus,
    String? currentUserRole,
  }) {
    return SpotClub(
      id: id,
      spotId: spotId,
      spotName: spotName,
      name: name,
      description: description,
      contactInfo: contactInfo,
      accessMode: accessMode ?? this.accessMode,
      inviteCode: inviteCode,
      verified: verified,
      membersCount: membersCount ?? this.membersCount,
      announcementsCount: announcementsCount ?? this.announcementsCount,
      pendingRequestsCount: pendingRequestsCount ?? this.pendingRequestsCount,
      currentUserMembershipStatus:
          currentUserMembershipStatus ?? this.currentUserMembershipStatus,
      currentUserRole: currentUserRole ?? this.currentUserRole,
      createdAtUtc: createdAtUtc,
    );
  }

  factory SpotClub.fromJson(Map<String, dynamic> json) {
    return SpotClub(
      id: (json['id'] ?? '').toString(),
      spotId: (json['spotId'] ?? '').toString(),
      spotName: (json['spotName'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      contactInfo: json['contactInfo'] as String?,
      accessMode: _parseEnumString(
        json['accessMode'],
        ['Open', 'ApprovalRequired'],
        'Open',
      ),
      inviteCode: json['inviteCode'] as String?,
      verified: json['verified'] as bool? ?? true,
      membersCount: (json['membersCount'] as num?)?.toInt() ?? 0,
      announcementsCount: (json['announcementsCount'] as num?)?.toInt() ?? 0,
      pendingRequestsCount:
          (json['pendingRequestsCount'] as num?)?.toInt() ?? 0,
      currentUserMembershipStatus: _parseEnumString(
        json['currentUserMembershipStatus'],
        ['None', 'Pending', 'Approved', 'Rejected'],
        'None',
      ),
      currentUserRole: _parseEnumString(
        json['currentUserRole'],
        ['None', 'Member', 'Admin'],
        'None',
      ),
      createdAtUtc: _parseDateTime(json['createdAtUtc']),
    );
  }
}

class ClubAnnouncement {
  final String id;
  final String clubId;
  final String authorId;
  final String authorName;
  final String content;
  final DateTime createdAtUtc;

  ClubAnnouncement({
    required this.id,
    required this.clubId,
    required this.authorId,
    required this.authorName,
    required this.content,
    required this.createdAtUtc,
  });

  factory ClubAnnouncement.fromJson(Map<String, dynamic> json) {
    return ClubAnnouncement(
      id: (json['id'] ?? '').toString(),
      clubId: (json['clubId'] ?? '').toString(),
      authorId: (json['authorId'] ?? '').toString(),
      authorName: (json['authorName'] ?? 'Admin').toString(),
      content: (json['content'] ?? '').toString(),
      createdAtUtc: _parseDateTime(json['createdAtUtc']),
    );
  }
}

class ClubMemberRequest {
  final String userId;
  final String username;
  final String fullName;
  final String? avatarUrl;
  final int skillLevel;
  final DateTime requestedAtUtc;

  ClubMemberRequest({
    required this.userId,
    required this.username,
    required this.fullName,
    this.avatarUrl,
    required this.skillLevel,
    required this.requestedAtUtc,
  });

  factory ClubMemberRequest.fromJson(Map<String, dynamic> json) {
    return ClubMemberRequest(
      userId: (json['userId'] ?? json['id'] ?? '').toString(),
      username: (json['username'] ?? json['userName'] ?? '').toString(),
      fullName: (json['fullName'] ?? json['username'] ?? '').toString(),
      avatarUrl: json['avatarUrl'] as String?,
      skillLevel: SkillLevelInfo.parse(json['skillLevel']),
      requestedAtUtc: _parseDateTime(
        json['requestedAtUtc'] ?? json['createdAtUtc'],
      ),
    );
  }
}

class ChatMessage {
  final String id;
  final String channelType; // Country | Club
  final String channelKey;
  final String? clubId;
  final String senderId;
  final String senderName;
  final String? senderAvatarUrl;
  final String content;
  final String? mediaUrl;
  final DateTime createdAtUtc;

  ChatMessage({
    required this.id,
    required this.channelType,
    required this.channelKey,
    this.clubId,
    required this.senderId,
    required this.senderName,
    this.senderAvatarUrl,
    required this.content,
    this.mediaUrl,
    required this.createdAtUtc,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final fullName = json['userFullName'] as String?;
    final userName = json['userName'] as String?;
    final fallbackSender = json['senderName'] as String?;
    final displayName = (fullName != null && fullName.trim().isNotEmpty)
        ? fullName
        : (userName != null && userName.trim().isNotEmpty)
        ? userName
        : (fallbackSender ?? 'Kiter');

    return ChatMessage(
      id: (json['id'] ?? '').toString(),
      channelType: _parseEnumString(
        json['channelType'],
        ['', 'Country', 'Club'],
        'Country',
      ),
      channelKey: (json['channelKey'] ?? '').toString(),
      clubId: json['clubId']?.toString(),
      senderId: (json['userId'] ?? json['senderId'] ?? '').toString(),
      senderName: displayName,
      senderAvatarUrl:
          (json['userAvatarUrl'] ?? json['senderAvatarUrl']) as String?,
      content: (json['content'] ?? '').toString(),
      mediaUrl: json['mediaUrl'] as String?,
      createdAtUtc: _parseDateTime(json['createdAtUtc']),
    );
  }
}

class MarketplaceListing {
  final String id;
  final String sellerId;
  final String sellerName;
  final String? sellerUsername;
  final String? sellerAvatarUrl;
  final String? sellerClubName;
  final String title;
  final String category;
  final String condition;
  final double priceBgn;
  final double priceEur;
  final int? year;
  final String? size;
  final String location;
  final String description;
  final List<String> imageUrls;
  bool isSold;
  bool isSavedByCurrentUser;
  final int inquiriesCount;
  final DateTime createdAtUtc;

  MarketplaceListing({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    this.sellerUsername,
    this.sellerAvatarUrl,
    this.sellerClubName,
    required this.title,
    required this.category,
    required this.condition,
    required this.priceBgn,
    required this.priceEur,
    this.year,
    this.size,
    required this.location,
    required this.description,
    this.imageUrls = const [],
    this.isSold = false,
    this.isSavedByCurrentUser = false,
    this.inquiriesCount = 0,
    DateTime? createdAtUtc,
  }) : createdAtUtc = createdAtUtc ?? DateTime.now();

  String? get primaryImageUrl => imageUrls.isNotEmpty ? imageUrls.first : null;
  double get displayPriceEur =>
      priceEur > 0 ? priceEur : (priceBgn / 1.95583).roundToDouble();

  factory MarketplaceListing.fromJson(Map<String, dynamic> json) {
    final priceBgn = (json['priceBgn'] as num?)?.toDouble() ?? 0.0;
    final priceEur =
        (json['priceEur'] as num?)?.toDouble() ??
        (priceBgn / 1.95583).roundToDouble();
    final rawUrls = json['imageUrls'] as List<dynamic>? ?? const [];
    final sellerFullName = json['sellerFullName'] as String?;
    final sellerUser = json['sellerUsername'] as String?;
    final sellerFallback = json['sellerName'] as String?;
    final sellerDisplay =
        (sellerFullName != null && sellerFullName.trim().isNotEmpty)
        ? sellerFullName
        : (sellerUser != null && sellerUser.trim().isNotEmpty)
        ? sellerUser
        : (sellerFallback ?? 'Kiter');

    return MarketplaceListing(
      id: (json['id'] ?? '').toString(),
      sellerId: (json['sellerId'] ?? '').toString(),
      sellerName: sellerDisplay,
      sellerUsername: sellerUser,
      sellerAvatarUrl: json['sellerAvatarUrl'] as String?,
      sellerClubName: json['sellerClubName'] as String?,
      title: (json['title'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      condition: (json['condition'] ?? '').toString(),
      priceBgn: priceBgn,
      priceEur: priceEur,
      year: (json['year'] as num?)?.toInt(),
      size: json['size'] as String?,
      location: (json['location'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      imageUrls: rawUrls.map((e) => e.toString()).toList(),
      isSold: json['isSold'] as bool? ?? false,
      isSavedByCurrentUser: json['isSavedByCurrentUser'] as bool? ?? false,
      inquiriesCount: (json['inquiriesCount'] as num?)?.toInt() ?? 0,
      createdAtUtc: _parseDateTime(json['createdAtUtc']),
    );
  }
}

class ListingInquiry {
  final String id;
  final String listingId;
  final String senderId;
  final String senderName;
  final String message;
  final DateTime createdAtUtc;

  ListingInquiry({
    required this.id,
    required this.listingId,
    required this.senderId,
    required this.senderName,
    required this.message,
    required this.createdAtUtc,
  });

  factory ListingInquiry.fromJson(Map<String, dynamic> json) {
    final fullName = json['senderFullName'] as String?;
    final username = json['senderUsername'] as String?;
    final fallback = json['senderName'] as String?;
    return ListingInquiry(
      id: (json['id'] ?? '').toString(),
      listingId: (json['listingId'] ?? '').toString(),
      senderId: (json['senderId'] ?? '').toString(),
      senderName: (fullName != null && fullName.trim().isNotEmpty)
          ? fullName
          : (username ?? fallback ?? 'Kiter'),
      message: (json['message'] ?? '').toString(),
      createdAtUtc: _parseDateTime(json['createdAtUtc']),
    );
  }
}

class AppNotification {
  final String id;
  final String? actorUserId;
  final String? actorUserName;
  final String? actorAvatarUrl;
  final String type;
  final String title;
  final String body;
  final String? targetType;
  final String? targetId;
  bool isRead;
  final DateTime createdAtUtc;

  AppNotification({
    required this.id,
    this.actorUserId,
    this.actorUserName,
    this.actorAvatarUrl,
    required this.type,
    required this.title,
    required this.body,
    this.targetType,
    this.targetId,
    this.isRead = false,
    required this.createdAtUtc,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final type = (json['type'] ?? 'System').toString();
    return AppNotification(
      id: (json['id'] ?? '').toString(),
      actorUserId: json['actorUserId']?.toString(),
      actorUserName: json['actorUserName'] as String?,
      actorAvatarUrl: json['actorAvatarUrl'] as String?,
      type: type,
      title: (json['title'] ?? 'Известие').toString(),
      body: (json['body'] ?? json['message'] ?? '').toString(),
      targetType: (json['targetType'] as String?) ?? type,
      targetId: json['targetId']?.toString(),
      isRead: json['isRead'] as bool? ?? false,
      createdAtUtc: _parseDateTime(json['createdAtUtc']),
    );
  }
}

class PresignMediaResponse {
  final String uploadUrl;
  final String publicUrl;
  final DateTime expiresAtUtc;

  PresignMediaResponse({
    required this.uploadUrl,
    required this.publicUrl,
    required this.expiresAtUtc,
  });

  factory PresignMediaResponse.fromJson(Map<String, dynamic> json) {
    return PresignMediaResponse(
      uploadUrl: (json['uploadUrl'] ?? '').toString(),
      publicUrl: (json['publicUrl'] ?? '').toString(),
      expiresAtUtc: _parseDateTime(json['expiresAtUtc']),
    );
  }
}
