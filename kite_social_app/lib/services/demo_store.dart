import '../models/models.dart';

/// Local in-memory demo store used exclusively when the user enters offline
/// demo mode or when the local backend is unreachable during preview.
class DemoStore {
  DemoStore._();
  static final DemoStore instance = DemoStore._();

  bool _initialized = false;

  late User demoUser;
  late List<Spot> spots;
  late List<KiteSession> sessions;
  late List<Post> posts;
  late Map<String, List<Comment>> commentsByPostId;
  late Map<String, SpotClub> clubsBySpotId;
  late Map<String, List<ClubAnnouncement>> announcementsByClubId;
  late Map<String, List<ClubMemberRequest>> requestsByClubId;
  late Map<String, List<ChatMessage>> countryChats;
  late Map<String, List<ChatMessage>> clubChats;
  late List<MarketplaceListing> listings;
  late List<AppNotification> notifications;
  late Set<String> windAlertSpotIds;
  late Map<String, PublicUserProfile> publicProfiles;

  void ensureInitialized() {
    if (_initialized) return;
    _initialized = true;

    final now = DateTime.now();

    demoUser = User(
      id: 'demo-user-1',
      username: 'aleks_kite',
      email: 'aleks@pwrzone.bg',
      fullName: 'Алекс Георгиев',
      skillLevel: SkillLevelInfo.advanced,
      bio: 'TwinTip & Big Air карайдер по Черноморието и Лемнос.',
      homeSpotId: 'spot-gradina',
      homeSpotName: 'Къмпинг Градина',
      createdAtUtc: now.subtract(const Duration(days: 180)),
    );

    spots = [
      Spot(
        id: 'spot-gradina',
        name: 'Къмпинг Градина',
        country: 'България',
        region: 'Созопол / Бургас',
        latitude: 42.4167,
        longitude: 27.6486,
        waterType: WaterTypeInfo.chop,
        bestWindDirections: 'N, NE, E',
        description:
            'Широк пясъчен плаж с отлични условия за фрийрайд и биг еър при североизточен вятър.',
        sessionsCount: 42,
        createdAtUtc: now.subtract(const Duration(days: 120)),
      ),
      Spot(
        id: 'spot-lozenets',
        name: 'Лозенец (Корал)',
        country: 'България',
        region: 'Царево',
        latitude: 42.2122,
        longitude: 27.8041,
        waterType: WaterTypeInfo.waves,
        bestWindDirections: 'NE, E, SE',
        description:
            'Класически спот за вълни и сърфборд сесии при силни есенни ветрове.',
        sessionsCount: 28,
        createdAtUtc: now.subtract(const Duration(days: 100)),
      ),
      Spot(
        id: 'spot-keros',
        name: 'Keros Bay',
        country: 'Гърция',
        region: 'Lemnos',
        latitude: 39.8975,
        longitude: 25.3742,
        waterType: WaterTypeInfo.flat,
        bestWindDirections: 'N, NE',
        description:
            'Огромна плитка лагуна с равен улей за фристайл и термичен Мелтеми вятър.',
        sessionsCount: 64,
        createdAtUtc: now.subtract(const Duration(days: 90)),
      ),
      Spot(
        id: 'spot-gokceada',
        name: 'Aydincik Beach',
        country: 'Турция',
        region: 'Gokceada',
        latitude: 40.1328,
        longitude: 25.9511,
        waterType: WaterTypeInfo.mixed,
        bestWindDirections: 'NE, E',
        description:
            'Един от най-ветровитите спотове на Егейско море с гладка вода от южната страна.',
        sessionsCount: 35,
        createdAtUtc: now.subtract(const Duration(days: 70)),
      ),
    ];

    clubsBySpotId = {
      'spot-gradina': SpotClub(
        id: 'club-gradina',
        spotId: 'spot-gradina',
        spotName: 'Къмпинг Градина',
        name: 'Gradina Kite Club',
        description:
            'Официален клуб на плажа на Градина. Станция за компресор, обучение и локална вятърна мрежа.',
        contactInfo: 'info@gradinakite.bg | +359 888 123 456',
        accessMode: 'Open',
        inviteCode: 'GRD-2026',
        verified: true,
        membersCount: 38,
        announcementsCount: 2,
        pendingRequestsCount: 1,
        currentUserMembershipStatus: 'Approved',
        currentUserRole: 'Admin',
        createdAtUtc: now.subtract(const Duration(days: 60)),
      ),
      'spot-keros': SpotClub(
        id: 'club-keros',
        spotId: 'spot-keros',
        spotName: 'Keros Bay',
        name: 'Lemnos Meltemi Crew',
        description:
            'Обединение на българските и гръцките райдъри на залива Керос.',
        contactInfo: 'keros@pwrzone.eu',
        accessMode: 'ApprovalRequired',
        inviteCode: 'KRS-7710',
        verified: true,
        membersCount: 54,
        announcementsCount: 1,
        pendingRequestsCount: 0,
        currentUserMembershipStatus: 'None',
        currentUserRole: 'None',
        createdAtUtc: now.subtract(const Duration(days: 45)),
      ),
    };

    announcementsByClubId = {
      'club-gradina': [
        ClubAnnouncement(
          id: 'ann-1',
          clubId: 'club-gradina',
          authorId: 'demo-user-1',
          authorName: 'Алекс Георгиев',
          content:
              'Уикенд прогноза: Очакваме стабилни 22-26 възела от СИ. Компресорът работи от 09:30.',
          createdAtUtc: now.subtract(const Duration(hours: 5)),
        ),
        ClubAnnouncement(
          id: 'ann-2',
          clubId: 'club-gradina',
          authorId: 'demo-user-1',
          authorName: 'Алекс Георгиев',
          content:
              'Молим всички райдъри да спазват зоната за кацане северно от бара.',
          createdAtUtc: now.subtract(const Duration(days: 2)),
        ),
      ],
      'club-keros': [
        ClubAnnouncement(
          id: 'ann-3',
          clubId: 'club-keros',
          authorId: 'demo-user-2',
          authorName: 'Николай Димитров',
          content:
              'Мелтеми сезонът стартира силно — сутрин 18 kn, следобед 25+ kn.',
          createdAtUtc: now.subtract(const Duration(days: 1)),
        ),
      ],
    };

    requestsByClubId = {
      'club-gradina': [
        ClubMemberRequest(
          userId: 'demo-user-3',
          username: 'elena_foil',
          fullName: 'Елена Стоянова',
          skillLevel: SkillLevelInfo.intermediate,
          requestedAtUtc: now.subtract(const Duration(hours: 3)),
        ),
      ],
    };

    sessions = [
      KiteSession(
        id: 'sess-1',
        userId: 'demo-user-1',
        userName: 'aleks_kite',
        spotId: 'spot-gradina',
        spotName: 'Къмпинг Градина',
        spotCountry: 'България',
        sessionDate: now.subtract(const Duration(days: 1)),
        durationMinutes: 115,
        windSpeedKnots: 24,
        kiteSize: 9,
        boardType: BoardTypeInfo.twinTip,
        maxJumpHeightMeters: 11.4,
        notes: 'Чист СИ вятър, перфектни кикъри пред залива.',
        createdAtUtc: now.subtract(const Duration(days: 1)),
      ),
      KiteSession(
        id: 'sess-2',
        userId: 'demo-user-1',
        userName: 'aleks_kite',
        spotId: 'spot-keros',
        spotName: 'Keros Bay',
        spotCountry: 'Гърция',
        sessionDate: now.subtract(const Duration(days: 6)),
        durationMinutes: 140,
        windSpeedKnots: 21,
        kiteSize: 10,
        boardType: BoardTypeInfo.hydrofoil,
        maxJumpHeightMeters: 8.2,
        notes: 'Дълъг даунуинд и фристайл до залез.',
        createdAtUtc: now.subtract(const Duration(days: 6)),
      ),
    ];

    posts = [
      Post(
        id: 'post-1',
        userId: 'demo-user-1',
        userName: 'aleks_kite',
        content:
            'Силни 24 възела на Градина днес! 9м крило беше точно на границата, нов личен рекорд 11.4м на WOO.',
        spotId: 'spot-gradina',
        spotName: 'Къмпинг Градина',
        kiteSessionId: 'sess-1',
        likesCount: 14,
        commentsCount: 2,
        isLikedByCurrentUser: false,
        createdAtUtc: now.subtract(const Duration(hours: 3)),
      ),
      Post(
        id: 'post-2',
        userId: 'demo-user-2',
        userName: 'niko_wave',
        content:
            'На Корал вълната се подреди перфектно за сърфборд следобед. Някой утре за ранно каране?',
        spotId: 'spot-lozenets',
        spotName: 'Лозенец (Корал)',
        likesCount: 9,
        commentsCount: 1,
        isLikedByCurrentUser: true,
        createdAtUtc: now.subtract(const Duration(hours: 9)),
      ),
    ];

    commentsByPostId = {
      'post-1': [
        Comment(
          id: 'comm-1',
          postId: 'post-1',
          userId: 'demo-user-2',
          userName: 'niko_wave',
          content: 'Браво за 11.4м! Утре пак ли си на Градина?',
          createdAtUtc: now.subtract(const Duration(hours: 2)),
        ),
        Comment(
          id: 'comm-2',
          postId: 'post-1',
          userId: 'demo-user-3',
          userName: 'elena_foil',
          content: 'Супер сесия, прогнозата за утре е още по-силна.',
          createdAtUtc: now.subtract(const Duration(hours: 1)),
        ),
      ],
      'post-2': [
        Comment(
          id: 'comm-3',
          postId: 'post-2',
          userId: 'demo-user-1',
          userName: 'aleks_kite',
          content: 'Аз тръгвам към 08:30 от Бургас.',
          createdAtUtc: now.subtract(const Duration(hours: 7)),
        ),
      ],
    };

    countryChats = {
      'България': [
        ChatMessage(
          id: 'msg-bg-1',
          channelType: 'Country',
          channelKey: 'България',
          senderId: 'demo-user-2',
          senderName: 'Николай Димитров',
          content:
              'Някой на Градина в момента? Колко възела показва станцията?',
          createdAtUtc: now.subtract(const Duration(minutes: 42)),
        ),
        ChatMessage(
          id: 'msg-bg-2',
          channelType: 'Country',
          channelKey: 'България',
          senderId: 'demo-user-1',
          senderName: 'Алекс Георгиев',
          content: '20-23 възела от СИ, идеално за 9м и 10м крила.',
          createdAtUtc: now.subtract(const Duration(minutes: 18)),
        ),
      ],
      'Гърция': [
        ChatMessage(
          id: 'msg-gr-1',
          channelType: 'Country',
          channelKey: 'Гърция',
          senderId: 'demo-user-3',
          senderName: 'Елена Стоянова',
          content: 'Керос духа стабилно цяла седмица, фериботът е по разписание.',
          createdAtUtc: now.subtract(const Duration(hours: 4)),
        ),
      ],
      'Турция': [],
    };

    clubChats = {
      'club-gradina': [
        ChatMessage(
          id: 'msg-club-1',
          channelType: 'Club',
          channelKey: 'club-gradina',
          clubId: 'club-gradina',
          senderId: 'demo-user-1',
          senderName: 'Алекс Георгиев',
          content: 'Добре дошли в чата на Gradina Kite Club!',
          createdAtUtc: now.subtract(const Duration(hours: 6)),
        ),
      ],
    };

    listings = [
      MarketplaceListing(
        id: 'list-1',
        sellerId: 'demo-user-2',
        sellerName: 'Николай Димитров',
        sellerUsername: 'niko_wave',
        sellerClubName: 'Gradina Kite Club',
        title: 'Duotone Evo SLS 9m (2024)',
        category: 'Крила',
        condition: 'Като ново',
        priceBgn: 2150,
        priceEur: 1099,
        year: 2024,
        size: '9 m2',
        location: 'Бургас / Градина',
        description:
            'Карано не повече от 10 пъти, без никакви ремонти или протривания. Включва оригинална раница.',
        isSold: false,
        isSavedByCurrentUser: false,
        inquiriesCount: 2,
        createdAtUtc: now.subtract(const Duration(days: 2)),
      ),
      MarketplaceListing(
        id: 'list-2',
        sellerId: 'demo-user-3',
        sellerName: 'Елена Стоянова',
        sellerUsername: 'elena_foil',
        sellerClubName: 'Lemnos Meltemi Crew',
        title: 'North Atmos Carbon 138x41',
        category: 'Бордове',
        condition: 'Добро',
        priceBgn: 980,
        priceEur: 501,
        year: 2023,
        size: '138x41 cm',
        location: 'София / Созопол',
        description:
            'Карбонов борд в отлично състояние с финки и падове. Дребни козметични следи по дъното.',
        isSold: false,
        isSavedByCurrentUser: true,
        inquiriesCount: 1,
        createdAtUtc: now.subtract(const Duration(days: 5)),
      ),
      MarketplaceListing(
        id: 'list-3',
        sellerId: 'demo-user-1',
        sellerName: 'Алекс Георгиев',
        sellerUsername: 'aleks_kite',
        sellerClubName: 'Gradina Kite Club',
        title: 'Mystic Majestic X Harness M',
        category: 'Трапци',
        condition: 'Ново',
        priceBgn: 620,
        priceEur: 317,
        year: 2025,
        size: 'M',
        location: 'Бургас',
        description:
            'Чисто нов карбонов трапец, неизползван с етикети и Stealth bar.',
        isSold: false,
        isSavedByCurrentUser: false,
        inquiriesCount: 0,
        createdAtUtc: now.subtract(const Duration(days: 1)),
      ),
    ];

    windAlertSpotIds = {'spot-gradina'};

    notifications = [
      AppNotification(
        id: 'notif-1',
        type: 'WindAlert',
        title: 'Силен вятър на Къмпинг Градина',
        body: 'Прогнозата премина прага от 18 възела (24 kn СИ).',
        targetType: 'Spot',
        targetId: 'spot-gradina',
        isRead: false,
        createdAtUtc: now.subtract(const Duration(minutes: 25)),
      ),
      AppNotification(
        id: 'notif-2',
        actorUserId: 'demo-user-2',
        actorUserName: 'niko_wave',
        type: 'Comment',
        title: 'Нов коментар на твоя пост',
        body: 'niko_wave: Браво за 11.4м! Утре пак ли си на Градина?',
        targetType: 'Post',
        targetId: 'post-1',
        isRead: false,
        createdAtUtc: now.subtract(const Duration(hours: 2)),
      ),
      AppNotification(
        id: 'notif-3',
        actorUserId: 'demo-user-3',
        actorUserName: 'elena_foil',
        type: 'ClubRequest',
        title: 'Нова заявка за Gradina Kite Club',
        body: 'Елена Стоянова заяви членство в клуба.',
        targetType: 'Spot',
        targetId: 'spot-gradina',
        isRead: true,
        createdAtUtc: now.subtract(const Duration(hours: 3)),
      ),
    ];

    publicProfiles = {
      'demo-user-1': PublicUserProfile(
        id: 'demo-user-1',
        username: 'aleks_kite',
        fullName: 'Алекс Георгиев',
        bio: 'TwinTip & Big Air карайдер по Черноморието и Лемнос.',
        skillLevel: SkillLevelInfo.advanced,
        homeSpotId: 'spot-gradina',
        homeSpotName: 'Къмпинг Градина',
        followersCount: 48,
        followingCount: 31,
        sessionsCount: 2,
        maxJumpHeightRecord: 11.4,
        isFollowedByCurrentUser: false,
        createdAtUtc: now.subtract(const Duration(days: 180)),
      ),
      'demo-user-2': PublicUserProfile(
        id: 'demo-user-2',
        username: 'niko_wave',
        fullName: 'Николай Димитров',
        bio: 'Wave & Strapless фен по Южното Черноморие.',
        skillLevel: SkillLevelInfo.pro,
        homeSpotId: 'spot-lozenets',
        homeSpotName: 'Лозенец (Корал)',
        followersCount: 83,
        followingCount: 27,
        sessionsCount: 39,
        maxJumpHeightRecord: 9.8,
        isFollowedByCurrentUser: true,
        createdAtUtc: now.subtract(const Duration(days: 240)),
      ),
      'demo-user-3': PublicUserProfile(
        id: 'demo-user-3',
        username: 'elena_foil',
        fullName: 'Елена Стоянова',
        bio: 'Hydrofoil и WingFoil изследовател.',
        skillLevel: SkillLevelInfo.intermediate,
        homeSpotId: 'spot-keros',
        homeSpotName: 'Keros Bay',
        followersCount: 29,
        followingCount: 42,
        sessionsCount: 18,
        maxJumpHeightRecord: 6.5,
        isFollowedByCurrentUser: false,
        createdAtUtc: now.subtract(const Duration(days: 120)),
      ),
    };
  }

  SessionStats computeStats() {
    if (sessions.isEmpty) {
      return const SessionStats();
    }
    var totalMinutes = 0;
    double? maxJump;
    final countsBySpot = <String, int>{};
    for (final s in sessions) {
      totalMinutes += s.durationMinutes;
      if (s.maxJumpHeightMeters != null &&
          (maxJump == null || s.maxJumpHeightMeters! > maxJump)) {
        maxJump = s.maxJumpHeightMeters;
      }
      countsBySpot[s.spotName] = (countsBySpot[s.spotName] ?? 0) + 1;
    }
    String? favSpot;
    var bestCount = -1;
    countsBySpot.forEach((spot, count) {
      if (count > bestCount) {
        bestCount = count;
        favSpot = spot;
      }
    });
    return SessionStats(
      totalSessions: sessions.length,
      totalMinutesOnWater: totalMinutes,
      maxJumpHeightRecord: maxJump,
      favoriteSpotName: favSpot,
    );
  }
}
