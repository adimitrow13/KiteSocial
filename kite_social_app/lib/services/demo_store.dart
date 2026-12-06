import '../models/models.dart';
import '../utils/wind_math.dart';

/// Local in-memory demo store used when in offline demo mode or when the API is unreachable.
class DemoStore {
  DemoStore._();
  static final DemoStore instance = DemoStore._();

  bool _initialized = false;
  int _vtmisTick = 0;

  late User demoUser;
  late Map<String, VtmisStation> vtmisStations;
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

  static const List<String> _compassPoints = [
    'N', 'NNE', 'NE', 'ENE', 'E', 'ESE', 'SE', 'SSE',
    'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW',
  ];

  void ensureInitialized() {
    if (_initialized) return;
    _initialized = true;

    final now = DateTime.now();

    demoUser = User(
      id: 'u1',
      username: 'alex_kiter',
      email: 'alex@pwrzone.bg',
      fullName: 'Александър Димитров',
      skillLevel: SkillLevelInfo.advanced,
      bio: 'Фокус върху Big Air и Hydrofoil по Черноморието и Егейско море.',
      homeSpotId: 's1',
      homeSpotName: 'Къмпинг Градина',
      kites: const [9, 12],
      badgeType: 'none',
      locationLat: 42.50,
      locationLon: 27.47,
      locationName: 'Бургас',
      createdAtUtc: now.subtract(const Duration(days: 180)),
    );

    vtmisStations = {
      'shabla': VtmisStation(
        id: 'shabla', station: 'VTMIS Шабла', kts: 22.1, ms: 11.4,
        gustKts: 26.8, direction: 'NE', flowDeg: 226, headingDeg: 46,
        temperatureC: 21.5, pressureHpa: 1015, updatedAt: '11:39', updatedAtUtc: now,
      ),
      'kaliakra': VtmisStation(
        id: 'kaliakra', station: 'VTMIS Калиакра', kts: 24.0, ms: 12.3,
        gustKts: 28.9, direction: 'NE', flowDeg: 220, headingDeg: 40,
        temperatureC: 21.8, pressureHpa: 1015, updatedAt: '11:39', updatedAtUtc: now,
      ),
      'balchik': VtmisStation(
        id: 'balchik', station: 'VTMIS Балчик', kts: 18.4, ms: 9.5,
        gustKts: 22.1, direction: 'ENE', flowDeg: 242, headingDeg: 62,
        temperatureC: 22.4, pressureHpa: 1016, updatedAt: '11:39', updatedAtUtc: now,
      ),
      'varna': VtmisStation(
        id: 'varna', station: 'VTMIS Варна', kts: 20.8, ms: 10.7,
        gustKts: 24.9, direction: 'ENE', flowDeg: 238, headingDeg: 58,
        temperatureC: 22.6, pressureHpa: 1016, updatedAt: '11:39', updatedAtUtc: now,
      ),
      'emine': VtmisStation(
        id: 'emine', station: 'VTMIS Емине', kts: 25.4, ms: 13.1,
        gustKts: 30.2, direction: 'NE', flowDeg: 218, headingDeg: 38,
        temperatureC: 23.0, pressureHpa: 1015, updatedAt: '11:39', updatedAtUtc: now,
      ),
      'nesebar': VtmisStation(
        id: 'nesebar', station: 'VTMIS Несебър', kts: 21.6, ms: 11.1,
        gustKts: 25.5, direction: 'NE', flowDeg: 224, headingDeg: 44,
        temperatureC: 23.5, pressureHpa: 1016, updatedAt: '11:39', updatedAtUtc: now,
      ),
      'pomorie': VtmisStation(
        id: 'pomorie', station: 'VTMIS Поморие', kts: 23.4, ms: 12.0,
        gustKts: 27.6, direction: 'NE', flowDeg: 222, headingDeg: 42,
        temperatureC: 23.9, pressureHpa: 1016, updatedAt: '11:39', updatedAtUtc: now,
      ),
      'burgas': VtmisStation(
        id: 'burgas', station: 'VTMIS Бургас', kts: 24.6, ms: 12.6,
        gustKts: 28.4, direction: 'NE', flowDeg: 222, headingDeg: 42,
        temperatureC: 24.2, pressureHpa: 1016, updatedAt: '11:39', updatedAtUtc: now,
      ),
    };

    spots = _buildSpotCatalog(now);

    clubsBySpotId = {
      's1': SpotClub(
        id: 'c1',
        spotId: 's1',
        spotName: 'Къмпинг Градина',
        name: 'Кайт Клуб Градина',
        description:
            'Официална база и училище на Къмпинг Градина. Спасителна лодка и гардероб.',
        contactInfo: 'info@gradinakite.bg | +359 888 123 456',
        accessMode: 'ApprovalRequired',
        inviteCode: 'GRADINA-26',
        verified: true,
        membersCount: 184,
        announcementsCount: 2,
        pendingRequestsCount: 2,
        currentUserMembershipStatus: 'Approved',
        currentUserRole: 'Admin',
        createdAtUtc: now.subtract(const Duration(days: 60)),
      ),
      'bg_pomorie': SpotClub(
        id: 'c_pomorie',
        spotId: 'bg_pomorie',
        spotName: 'Поморие (Косата)',
        name: 'Pomorie Kite Club',
        description: 'Официална база до солниците на Поморие.',
        contactInfo: 'pomorie@pwrzone.bg',
        accessMode: 'Open',
        inviteCode: 'POMORIE-26',
        verified: true,
        membersCount: 132,
        announcementsCount: 1,
        pendingRequestsCount: 0,
        currentUserMembershipStatus: 'Approved',
        currentUserRole: 'Member',
        createdAtUtc: now.subtract(const Duration(days: 50)),
      ),
      'bg_iskar': SpotClub(
        id: 'c_iskar',
        spotId: 'bg_iskar',
        spotName: 'Язовир Искър',
        name: 'BORA Club Iskar',
        description: 'Уиндсърф, уингфойл и кайт база на Язовир Искър.',
        contactInfo: 'iskar@pwrzone.bg',
        accessMode: 'Open',
        inviteCode: 'ISKAR-26',
        verified: true,
        membersCount: 95,
        announcementsCount: 1,
        pendingRequestsCount: 0,
        currentUserMembershipStatus: 'None',
        currentUserRole: 'None',
        createdAtUtc: now.subtract(const Duration(days: 40)),
      ),
      's3': SpotClub(
        id: 'c3',
        spotId: 's3',
        spotName: 'Лимнос (Керос)',
        name: 'Keros Surf & Kite',
        description: 'Мелтеми център на залива Керос.',
        contactInfo: 'keros@pwrzone.eu',
        accessMode: 'Open',
        inviteCode: 'KEROS-26',
        verified: true,
        membersCount: 156,
        announcementsCount: 1,
        pendingRequestsCount: 0,
        currentUserMembershipStatus: 'None',
        currentUserRole: 'None',
        createdAtUtc: now.subtract(const Duration(days: 45)),
      ),
      's2': SpotClub(
        id: 'c2',
        spotId: 's2',
        spotName: 'Гьокова (Akyaka)',
        name: 'Akyaka Kite Club',
        description: 'Лагуна Гьокова — термичен вятър и обучение.',
        contactInfo: 'akyaka@pwrzone.eu',
        accessMode: 'ApprovalRequired',
        inviteCode: 'AKYAKA-26',
        verified: true,
        membersCount: 310,
        announcementsCount: 1,
        pendingRequestsCount: 0,
        currentUserMembershipStatus: 'None',
        currentUserRole: 'None',
        createdAtUtc: now.subtract(const Duration(days: 70)),
      ),
    };

    announcementsByClubId = {
      'c1': [
        ClubAnnouncement(
          id: 'a1',
          clubId: 'c1',
          authorId: 'c1_acc',
          authorName: 'Кайт Клуб Градина',
          content:
              'Спасителната лодка е на позиция до 18:30 ч. Радиоканал 16. Североизтокът на Градина е стабилен 24 kts.',
          createdAtUtc: now.subtract(const Duration(hours: 2)),
        ),
        ClubAnnouncement(
          id: 'a2',
          clubId: 'c1',
          authorId: 'c1_acc',
          authorName: 'Кайт Клуб Градина',
          content: 'Новите сезонни карти за гардероба са на рецепцията.',
          createdAtUtc: now.subtract(const Duration(days: 1)),
        ),
      ],
      'c_pomorie': [
        ClubAnnouncement(
          id: 'ap1',
          clubId: 'c_pomorie',
          authorId: 'u2',
          authorName: 'Pomorie Kite Club',
          content: 'Термиката на Косата влезе рано, стабилни 23 възела NE.',
          createdAtUtc: now.subtract(const Duration(hours: 1)),
        ),
      ],
      'c_iskar': [
        ClubAnnouncement(
          id: 'ai1',
          clubId: 'c_iskar',
          authorId: 'u3',
          authorName: 'BORA Club Iskar',
          content: 'Термиката следобед ще качи 15-18 възела — идеално за уингфойл.',
          createdAtUtc: now.subtract(const Duration(hours: 3)),
        ),
      ],
      'c3': [
        ClubAnnouncement(
          id: 'a4',
          clubId: 'c3',
          authorId: 'u2',
          authorName: 'Keros Surf & Kite',
          content: 'Мелтеми 22-28 възела през целия уикенд.',
          createdAtUtc: now.subtract(const Duration(hours: 4)),
        ),
      ],
      'c2': [
        ClubAnnouncement(
          id: 'a3',
          clubId: 'c2',
          authorId: 'u2',
          authorName: 'Akyaka Kite Club',
          content: 'Термиката днес се очаква след 13:00 ч., 18-22 възела.',
          createdAtUtc: now.subtract(const Duration(hours: 5)),
        ),
      ],
    };

    requestsByClubId = {
      'c1': [
        ClubMemberRequest(
          userId: 'r1',
          username: 'niko_foil',
          fullName: 'Николай Колев',
          skillLevel: SkillLevelInfo.advanced,
          requestedAtUtc: now.subtract(const Duration(hours: 2)),
        ),
        ClubMemberRequest(
          userId: 'r2',
          username: 'rado_wind',
          fullName: 'Радослав Янев',
          skillLevel: SkillLevelInfo.intermediate,
          requestedAtUtc: now.subtract(const Duration(hours: 4)),
        ),
      ],
    };

    sessions = [
      KiteSession(
        id: 'ms1',
        userId: 'u1',
        userName: 'alex_kiter',
        spotId: 's1',
        spotName: 'Къмпинг Градина',
        spotCountry: 'България',
        sessionDate: now.subtract(const Duration(days: 1)),
        durationMinutes: 90,
        windSpeedKnots: 24,
        kiteSize: 9,
        boardType: BoardTypeInfo.twinTip,
        maxJumpHeightMeters: 12.4,
        notes: 'Чист СИ вятър пред базата.',
        createdAtUtc: now.subtract(const Duration(days: 1)),
      ),
      KiteSession(
        id: 'ms2',
        userId: 'u1',
        userName: 'alex_kiter',
        spotId: 's1',
        spotName: 'Къмпинг Градина',
        spotCountry: 'България',
        sessionDate: now.subtract(const Duration(days: 7)),
        durationMinutes: 120,
        windSpeedKnots: 21,
        kiteSize: 10,
        boardType: BoardTypeInfo.twinTip,
        maxJumpHeightMeters: 10.8,
        notes: 'Супер фрийрайд сесия.',
        createdAtUtc: now.subtract(const Duration(days: 7)),
      ),
      KiteSession(
        id: 'ms3',
        userId: 'u1',
        userName: 'alex_kiter',
        spotId: 's2',
        spotName: 'Гьокова (Akyaka)',
        spotCountry: 'Турция',
        sessionDate: now.subtract(const Duration(days: 28)),
        durationMinutes: 135,
        windSpeedKnots: 19,
        kiteSize: 12,
        boardType: BoardTypeInfo.hydrofoil,
        maxJumpHeightMeters: null,
        notes: 'Гладка вода с термика.',
        createdAtUtc: now.subtract(const Duration(days: 28)),
      ),
    ];

    posts = [
      Post(
        id: 'p1',
        kind: 'safety',
        expires: '18:30',
        userId: 'c1_acc',
        userName: 'gradina_club',
        authorFullName: 'Кайт Клуб Градина',
        badgeType: 'club',
        spotId: 's1',
        spotName: 'Къмпинг Градина',
        content:
            'Спасителната лодка е на позиция до 18:30 ч. Североизтокът на Градина е стабилен 24 kts — зоната пред базата е маркирана с жълти буйове.',
        likesCount: 34,
        commentsCount: 2,
        quotesCount: 4,
        isLikedByCurrentUser: true,
        isSavedByCurrentUser: false,
        createdAtUtc: now.subtract(const Duration(minutes: 18)),
      ),
      Post(
        id: 'p6',
        userId: 'u3',
        userName: 'elena_wave',
        authorFullName: 'Елена Тодорова',
        badgeType: 'none',
        spotId: 'bg_pomorie',
        spotName: 'Поморие (Косата)',
        content: 'Термиката на Косата влезе, водата е гладка до солниците.',
        report: const ConditionReport(
          kts: 23,
          dir: 'NE',
          flowDeg: 225,
          wave: '0.4',
          ageMin: 12,
        ),
        likesCount: 8,
        commentsCount: 0,
        quotesCount: 0,
        isLikedByCurrentUser: false,
        isSavedByCurrentUser: false,
        createdAtUtc: now.subtract(const Duration(minutes: 12)),
      ),
      Post(
        id: 'p7',
        userId: 'u2',
        userName: 'martin_pro',
        authorFullName: 'Мартин Николов',
        badgeType: 'pro',
        spotId: 's4',
        spotName: 'Крапец / Шабла',
        content: 'Сутринта имаше 22 възела и хубава вълна на северния плаж.',
        report: const ConditionReport(
          kts: 22,
          dir: 'NE',
          flowDeg: 225,
          wave: '1.4',
          ageMin: 190,
        ),
        likesCount: 6,
        commentsCount: 0,
        quotesCount: 0,
        isLikedByCurrentUser: false,
        isSavedByCurrentUser: false,
        createdAtUtc: now.subtract(const Duration(hours: 3)),
      ),
      Post(
        id: 'p2',
        userId: 'u2',
        userName: 'martin_pro',
        authorFullName: 'Мартин Николов',
        badgeType: 'pro',
        spotId: 's1',
        spotName: 'Къмпинг Градина',
        content:
            'Карал съм това крило миналата седмица — платът шумоли като нов и държи страхотен хенгтайм.',
        quote: const PostQuote(
          kind: 'listing',
          refId: 'l1',
          author: 'Пазар · Мартин Николов',
          badgeType: 'none',
          title: 'Duotone Evo SLS 9m²',
          meta: '945 € · 9 m² · 2024 · Бургас',
        ),
        likesCount: 19,
        commentsCount: 1,
        quotesCount: 2,
        isLikedByCurrentUser: false,
        isSavedByCurrentUser: true,
        createdAtUtc: now.subtract(const Duration(hours: 1)),
      ),
      Post(
        id: 'p3',
        userId: 'u3',
        userName: 'elena_wave',
        authorFullName: 'Елена Тодорова',
        badgeType: 'none',
        spotId: 's1',
        spotName: 'Къмпинг Градина',
        content:
            'Тръгвам с буса от Бургас в 09:00, имам 2 свободни места за екипировка и карачи.',
        quote: const PostQuote(
          kind: 'announcement',
          refId: 's1',
          author: 'Кайт Клуб Градина',
          badgeType: 'club',
          title: 'Клубна обява · 09:30',
          meta: 'Спасителната лодка е на позиция до 18:30 ч. Радиоканал 16.',
        ),
        likesCount: 15,
        commentsCount: 0,
        quotesCount: 1,
        isLikedByCurrentUser: false,
        isSavedByCurrentUser: false,
        createdAtUtc: now.subtract(const Duration(hours: 3)),
      ),
      Post(
        id: 'p4',
        userId: 'u2',
        userName: 'martin_pro',
        authorFullName: 'Мартин Николов',
        badgeType: 'pro',
        spotId: 's1',
        spotName: 'Къмпинг Градина',
        kiteSessionId: 'sess-p4',
        content:
            'Отличен следобед. Североизтокът влезе точно по прогноза — чисто каране и нов личен рекорд.',
        mediaCaption: 'Big Air · 12.8 m · Градина',
        sessionSummary: const PostSessionSummary(
          durationMinutes: 85,
          kiteSize: 9,
          boardLabel: 'TwinTip',
          jumpHeightMeters: 12.8,
          windKnots: 26,
        ),
        likesCount: 41,
        commentsCount: 0,
        quotesCount: 3,
        isLikedByCurrentUser: true,
        isSavedByCurrentUser: false,
        createdAtUtc: now.subtract(const Duration(hours: 5)),
      ),
      Post(
        id: 'p5',
        userId: 'u1',
        userName: 'alex_kiter',
        authorFullName: 'Александър Димитров',
        badgeType: 'none',
        spotId: 's4',
        spotName: 'Крапец / Шабла',
        kiteSessionId: 'sess-p5',
        content:
            'Чисти вълни на северния плаж. С Hydrofoil беше изключително гладко при 22 възела.',
        sessionSummary: const PostSessionSummary(
          durationMinutes: 105,
          kiteSize: 10,
          boardLabel: 'Foil',
          windKnots: 22,
        ),
        likesCount: 12,
        commentsCount: 0,
        quotesCount: 0,
        isLikedByCurrentUser: false,
        isSavedByCurrentUser: false,
        createdAtUtc: now.subtract(const Duration(days: 1)),
      ),
    ];

    commentsByPostId = {
      'p1': [
        Comment(
          id: 'r1',
          postId: 'p1',
          userId: 'u2',
          userName: 'martin_pro',
          authorFullName: 'Мартин Николов',
          badgeType: 'pro',
          content: 'Благодаря на екипа, на вода сме с 9-ки до 17:00 ч.',
          followUp: Comment(
            id: 'r1_2',
            postId: 'p1',
            userId: 'c1_acc',
            userName: 'gradina_club',
            authorFullName: 'Кайт Клуб Градина',
            badgeType: 'club',
            content: 'Радиоканал 16 е активен през целия ден при нужда.',
            createdAtUtc: now.subtract(const Duration(minutes: 10)),
          ),
          createdAtUtc: now.subtract(const Duration(minutes: 14)),
        ),
        Comment(
          id: 'r2',
          postId: 'p1',
          userId: 'u3',
          userName: 'elena_wave',
          authorFullName: 'Елена Тодорова',
          badgeType: 'none',
          content: 'Има ли свободни места на паркинга зад базата?',
          createdAtUtc: now.subtract(const Duration(minutes: 7)),
        ),
      ],
      'p2': [
        Comment(
          id: 'r3',
          postId: 'p2',
          userId: 'u3',
          userName: 'elena_wave',
          authorFullName: 'Елена Тодорова',
          badgeType: 'none',
          content: 'Пратих запитване, ще мина да го видя утре на плажа.',
          createdAtUtc: now.subtract(const Duration(minutes: 42)),
        ),
      ],
    };

    countryChats = {
      'България': [
        ChatMessage(
          id: 'cc1',
          channelType: 'Country',
          channelKey: 'България',
          senderId: 'u4',
          senderName: 'Иван Георгиев',
          content: 'Някой пътува ли от София към Градина в събота сутрин?',
          createdAtUtc: now.subtract(const Duration(minutes: 45)),
        ),
        ChatMessage(
          id: 'cc2',
          channelType: 'Country',
          channelKey: 'България',
          senderId: 'u1',
          senderName: 'Александър Димитров',
          content: 'Да, тръгвам в 06:30 ч., имам място за два комплекта екипировка.',
          createdAtUtc: now.subtract(const Duration(minutes: 30)),
        ),
        ChatMessage(
          id: 'cc3',
          channelType: 'Country',
          channelKey: 'България',
          senderId: 'u2',
          senderName: 'Мартин Николов',
          content: 'На Градина вече духа 24 възела NE, влизаме с 9-ки.',
          createdAtUtc: now.subtract(const Duration(minutes: 12)),
        ),
      ],
      'Гърция': [
        ChatMessage(
          id: 'cc4',
          channelType: 'Country',
          channelKey: 'Гърция',
          senderId: 'u6',
          senderName: 'Тодор Христов',
          content: 'На Керос прогнозата е плътни 26 възела до понеделник.',
          createdAtUtc: now.subtract(const Duration(hours: 2)),
        ),
      ],
      'Турция': [
        ChatMessage(
          id: 'cc5',
          channelType: 'Country',
          channelKey: 'Турция',
          senderId: 'u5',
          senderName: 'Александър М.',
          content: 'На Гьокова духа чисто за 10-ка и 12-ка.',
          createdAtUtc: now.subtract(const Duration(hours: 3)),
        ),
      ],
    };

    clubChats = {
      'c1': [
        ChatMessage(
          id: 'm1',
          channelType: 'Club',
          channelKey: 'c1',
          clubId: 'c1',
          senderId: 'u2',
          senderName: 'Мартин Николов',
          content: 'Вятърът се вдигна на 24 възела, перфектно за 9-ка.',
          createdAtUtc: now.subtract(const Duration(minutes: 35)),
        ),
        ChatMessage(
          id: 'm2',
          channelType: 'Club',
          channelKey: 'c1',
          clubId: 'c1',
          senderId: 'u1',
          senderName: 'Александър Димитров',
          content: 'Влизам след 15 минути до спасителния пост.',
          createdAtUtc: now.subtract(const Duration(minutes: 25)),
        ),
      ],
      'c_pomorie': [
        ChatMessage(
          id: 'mp1',
          channelType: 'Club',
          channelKey: 'c_pomorie',
          clubId: 'c_pomorie',
          senderId: 'u2',
          senderName: 'Мартин Николов',
          content: 'Има достатъчно място до солниците.',
          createdAtUtc: now.subtract(const Duration(minutes: 40)),
        ),
      ],
    };

    listings = [
      MarketplaceListing(
        id: 'l1',
        sellerId: 'u2',
        sellerName: 'Мартин Николов',
        sellerUsername: 'martin_pro',
        sellerClubName: 'Кайт Клуб Градина',
        title: 'Duotone Evo SLS 9m²',
        category: 'Крила',
        condition: 'Като ново',
        priceBgn: 1848,
        priceEur: 945,
        year: 2024,
        size: '9 m²',
        location: 'Бургас',
        description:
            'Карано 10 пъти миналото лято, без лепенки и ремонти. Платът шумоли като нов.',
        isSold: false,
        isSavedByCurrentUser: false,
        inquiriesCount: 2,
        createdAtUtc: now.subtract(const Duration(days: 2)),
      ),
      MarketplaceListing(
        id: 'l2',
        sellerId: 'u3',
        sellerName: 'Елена Тодорова',
        sellerUsername: 'elena_wave',
        sellerClubName: 'Кайт Клуб Градина',
        title: 'North Atmos Carbon 138x41',
        category: 'Бордове',
        condition: 'Добро',
        priceBgn: 978,
        priceEur: 500,
        year: 2023,
        size: '138x41 см',
        location: 'София',
        description:
            'Пълен карбон за Big Air и фристайл. Включени са падове, страпове и 40 мм финки.',
        isSold: false,
        isSavedByCurrentUser: true,
        inquiriesCount: 1,
        createdAtUtc: now.subtract(const Duration(days: 4)),
      ),
      MarketplaceListing(
        id: 'l3',
        sellerId: 'u4',
        sellerName: 'Стефан Вълчев',
        sellerUsername: 'stefan_bar',
        title: 'Core Sensor 3S Pro Бар',
        category: 'Барове',
        condition: 'Ново',
        priceBgn: 640,
        priceEur: 327,
        year: 2025,
        size: '24 м линии',
        location: 'Варна',
        description: 'Чисто нов неразопакован карбонов бар Core Sensor 3S Pro.',
        isSold: false,
        isSavedByCurrentUser: false,
        inquiriesCount: 0,
        createdAtUtc: now.subtract(const Duration(days: 1)),
      ),
      MarketplaceListing(
        id: 'l4',
        sellerId: 'u1',
        sellerName: 'Александър Димитров',
        sellerUsername: 'alex_kiter',
        sellerClubName: 'Кайт Клуб Градина',
        title: 'Mystic Majestic X Carbon',
        category: 'Трапци',
        condition: 'Като ново',
        priceBgn: 420,
        priceEur: 215,
        year: 2024,
        size: 'Размер L',
        location: 'Бургас',
        description:
            'Твърд карбонов гръб Bionic Core Frame, без драскотини, комплект със Stealth кука.',
        isSold: false,
        isSavedByCurrentUser: false,
        inquiriesCount: 0,
        createdAtUtc: now.subtract(const Duration(days: 3)),
      ),
    ];

    windAlertSpotIds = {'s1'};

    notifications = [
      AppNotification(
        id: 'n1',
        type: 'ClubApproved',
        title: 'Одобрено членство',
        body: 'Вече си официален член на Кайт Клуб Градина.',
        targetType: 'Spot',
        targetId: 's1',
        isRead: false,
        createdAtUtc: now.subtract(const Duration(minutes: 20)),
      ),
      AppNotification(
        id: 'n2',
        actorUserId: 'u3',
        actorUserName: 'elena_wave',
        type: 'Quote',
        title: 'Цитат във Фийда',
        body: 'Елена Тодорова сподели клубната обява за Градина.',
        targetType: 'Post',
        targetId: 'p3',
        isRead: false,
        createdAtUtc: now.subtract(const Duration(hours: 1)),
      ),
      AppNotification(
        id: 'n3',
        actorUserId: 'u2',
        actorUserName: 'martin_pro',
        type: 'Comment',
        title: 'Отговор в нишка',
        body: 'Мартин Николов отговори на поста за Къмпинг Градина.',
        targetType: 'Post',
        targetId: 'p1',
        isRead: true,
        createdAtUtc: now.subtract(const Duration(hours: 2)),
      ),
    ];

    publicProfiles = {
      'u1': PublicUserProfile(
        id: 'u1',
        username: 'alex_kiter',
        fullName: 'Александър Димитров',
        bio: 'Фокус върху Big Air и Hydrofoil по Черноморието и Егейско море.',
        skillLevel: SkillLevelInfo.advanced,
        homeSpotId: 's1',
        homeSpotName: 'Къмпинг Градина',
        followersCount: 64,
        followingCount: 38,
        sessionsCount: 3,
        maxJumpHeightRecord: 12.4,
        isFollowedByCurrentUser: false,
        createdAtUtc: now.subtract(const Duration(days: 180)),
      ),
      'u2': PublicUserProfile(
        id: 'u2',
        username: 'martin_pro',
        fullName: 'Мартин Николов',
        bio: 'Инструктор в Кайт Клуб Градина. Big Air и тестове на нови модели.',
        skillLevel: SkillLevelInfo.pro,
        homeSpotId: 's1',
        homeSpotName: 'Къмпинг Градина',
        followersCount: 184,
        followingCount: 42,
        sessionsCount: 67,
        maxJumpHeightRecord: 14.2,
        isFollowedByCurrentUser: true,
        createdAtUtc: now.subtract(const Duration(days: 300)),
      ),
      'u3': PublicUserProfile(
        id: 'u3',
        username: 'elena_wave',
        fullName: 'Елена Тодорова',
        bio: 'Любител на вълните и фристайла.',
        skillLevel: SkillLevelInfo.advanced,
        homeSpotId: 's1',
        homeSpotName: 'Къмпинг Градина',
        followersCount: 96,
        followingCount: 51,
        sessionsCount: 39,
        maxJumpHeightRecord: 8.6,
        isFollowedByCurrentUser: false,
        createdAtUtc: now.subtract(const Duration(days: 220)),
      ),
      'c1_acc': PublicUserProfile(
        id: 'c1_acc',
        username: 'gradina_club',
        fullName: 'Кайт Клуб Градина',
        bio: 'Официална база и училище на Къмпинг Градина. Спасителна лодка и гардероб.',
        skillLevel: SkillLevelInfo.pro,
        homeSpotId: 's1',
        homeSpotName: 'Къмпинг Градина',
        followersCount: 512,
        followingCount: 8,
        sessionsCount: 142,
        isFollowedByCurrentUser: true,
        createdAtUtc: now.subtract(const Duration(days: 400)),
      ),
    };
  }

  List<VtmisStation> refreshVtmisTick() {
    ensureInitialized();
    _vtmisTick += 1;
    const deltas = [0.6, -0.4, 0.8, -0.5];
    final delta = deltas[(_vtmisTick - 1) % deltas.length];
    final headingDelta = _vtmisTick % 2 == 0 ? -2 : 3;
    final now = DateTime.now();
    final updatedStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    var idx = 0;
    final updatedMap = <String, VtmisStation>{};
    for (final entry in vtmisStations.entries) {
      final v = entry.value;
      final d = idx % 2 == 0 ? delta : -delta * 0.8;
      final nextKts = ((v.kts + d).clamp(8.0, 42.0) * 10).round() / 10.0;
      final nextMs = ((nextKts * 0.514444) * 10).round() / 10.0;
      final nextGust =
          (((v.gustKts + d * 1.1) > (nextKts + 2.5)
                      ? (v.gustKts + d * 1.1)
                      : (nextKts + 2.5)) *
                  10)
              .round() /
          10.0;
      final nextHeading = ((v.headingDeg + headingDelta) % 360 + 360) % 360;
      final nextFlow = (nextHeading + 180) % 360;
      final dir = _compassPoints[((nextHeading / 22.5).round()) % 16];

      updatedMap[entry.key] = VtmisStation(
        id: v.id,
        station: v.station,
        kts: nextKts,
        ms: nextMs,
        gustKts: nextGust,
        direction: dir,
        flowDeg: nextFlow,
        headingDeg: nextHeading,
        temperatureC: v.temperatureC,
        pressureHpa: v.pressureHpa,
        updatedAt: updatedStr,
        updatedAtUtc: now,
        source: v.source,
      );
      idx++;
    }
    vtmisStations = updatedMap;
    return vtmisStations.values.toList();
  }

  SpotForecast buildForecastForSpot(Spot spot) {
    if (spot.forecast != null) return spot.forecast!;
    final isInland = (spot.region == 'София' ||
        spot.region == 'Пловдив' ||
        spot.region == 'Родопи' ||
        spot.name.contains('Язовир') ||
        spot.name.contains('Струма') ||
        spot.name.contains('Казичене') ||
        spot.name.contains('Welldoers'));
    final v = spot.vtmisStationId != null ? vtmisStations[spot.vtmisStationId!] : null;
    final parsed = WindMath.parseLiveWindText(spot.liveWind);
    final baseKts = v != null
        ? v.kts.round()
        : parsed != null
            ? parsed.kts.round()
            : isInland
                ? 15
                : 20;
    final baseDir = v != null
        ? v.direction
        : parsed != null
            ? parsed.dir
            : isInland
                ? 'NW'
                : 'NE';
    final baseDeg = v != null
        ? v.flowDeg.toDouble()
        : parsed != null
            ? parsed.deg
            : isInland
                ? 135.0
                : 225.0;
    final waveVal = isInland ? '0.2' : '0.7';

    List<HourlyWindSlot> slotsForDay(int dayOffset) {
      final deltas = dayOffset == 0
          ? const [-5, -2, 0, 2, -1, -4]
          : dayOffset == 1
              ? const [-6, -3, -1, 1, -3, -6]
              : const [-4, -1, 2, 3, 0, -4];
      const hours = ['09ч', '11ч', '13ч', '15ч', '17ч', '19ч'];
      const temps = [21, 23, 24, 24, 22, 20];
      return List.generate(6, (i) {
        final kts = (baseKts + deltas[i]).clamp(7, 38);
        return HourlyWindSlot(
          hourLabel: hours[i],
          kts: kts,
          gustKts: kts + 4,
          dir: baseDir,
          flowDeg: baseDeg,
          waveMeters: waveVal,
          temperatureC: temps[i],
        );
      });
    }

    return SpotForecast(
      spotId: spot.id,
      waterTempC: spot.country == 'Гърция'
          ? '21°'
          : spot.country == 'Турция'
              ? '22°'
              : (isInland ? '21°' : '19°'),
      liveStation: v,
      isInland: isInland,
      days: [
        DailyWindForecast(label: 'Днес', slots: slotsForDay(0)),
        DailyWindForecast(label: 'Утре', slots: slotsForDay(1)),
        DailyWindForecast(label: 'Сб', slots: slotsForDay(2)),
      ],
    );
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

  List<Spot> _buildSpotCatalog(DateTime now) {
    return [
      Spot(
        id: 's1',
        name: 'Къмпинг Градина',
        shortName: 'Градина',
        country: 'България',
        region: 'Черноморец',
        latitude: 42.41,
        longitude: 27.64,
        waterType: WaterTypeInfo.mixed,
        bestWindDirections: 'NE, E, SE',
        sports: const ['Кайт', 'Уиндсърф', 'Уингфойл', 'SUP / Каяк'],
        vtmisStationId: 'burgas',
        liveWind: '24 kts NE',
        onWater: 20,
        sessionsCount: 142,
        description:
            'Широк пясъчен залив с плитка вода, идеален за прогрес, Big Air и свободно каране.',
        forecast: const SpotForecast(
          spotId: 's1',
          waterTempC: '19°',
          days: [
            DailyWindForecast(label: 'Днес', slots: [
              HourlyWindSlot(hourLabel: '09ч', kts: 18, gustKts: 22, dir: 'NE', flowDeg: 225, waveMeters: '0.6', temperatureC: 21),
              HourlyWindSlot(hourLabel: '11ч', kts: 21, gustKts: 25, dir: 'NE', flowDeg: 225, waveMeters: '0.7', temperatureC: 23),
              HourlyWindSlot(hourLabel: '13ч', kts: 24, gustKts: 29, dir: 'NE', flowDeg: 220, waveMeters: '0.8', temperatureC: 25),
              HourlyWindSlot(hourLabel: '15ч', kts: 26, gustKts: 31, dir: 'NE', flowDeg: 215, waveMeters: '0.9', temperatureC: 25),
              HourlyWindSlot(hourLabel: '17ч', kts: 23, gustKts: 27, dir: 'ENE', flowDeg: 240, waveMeters: '0.8', temperatureC: 24),
              HourlyWindSlot(hourLabel: '19ч', kts: 19, gustKts: 22, dir: 'E', flowDeg: 265, waveMeters: '0.6', temperatureC: 21),
            ]),
            DailyWindForecast(label: 'Утре', slots: [
              HourlyWindSlot(hourLabel: '09ч', kts: 14, gustKts: 17, dir: 'E', flowDeg: 265, waveMeters: '0.4', temperatureC: 22),
              HourlyWindSlot(hourLabel: '11ч', kts: 17, gustKts: 21, dir: 'ESE', flowDeg: 290, waveMeters: '0.5', temperatureC: 24),
              HourlyWindSlot(hourLabel: '13ч', kts: 20, gustKts: 24, dir: 'SE', flowDeg: 310, waveMeters: '0.6', temperatureC: 26),
              HourlyWindSlot(hourLabel: '15ч', kts: 22, gustKts: 26, dir: 'SE', flowDeg: 315, waveMeters: '0.7', temperatureC: 26),
              HourlyWindSlot(hourLabel: '17ч', kts: 18, gustKts: 22, dir: 'ESE', flowDeg: 295, waveMeters: '0.5', temperatureC: 24),
              HourlyWindSlot(hourLabel: '19ч', kts: 14, gustKts: 17, dir: 'E', flowDeg: 270, waveMeters: '0.4', temperatureC: 22),
            ]),
            DailyWindForecast(label: 'Сб', slots: [
              HourlyWindSlot(hourLabel: '09ч', kts: 11, gustKts: 14, dir: 'N', flowDeg: 180, waveMeters: '0.3', temperatureC: 20),
              HourlyWindSlot(hourLabel: '11ч', kts: 15, gustKts: 18, dir: 'NNE', flowDeg: 200, waveMeters: '0.4', temperatureC: 22),
              HourlyWindSlot(hourLabel: '13ч', kts: 18, gustKts: 22, dir: 'NE', flowDeg: 225, waveMeters: '0.5', temperatureC: 24),
              HourlyWindSlot(hourLabel: '15ч', kts: 19, gustKts: 23, dir: 'NE', flowDeg: 225, waveMeters: '0.6', temperatureC: 24),
              HourlyWindSlot(hourLabel: '17ч', kts: 16, gustKts: 20, dir: 'ENE', flowDeg: 245, waveMeters: '0.5', temperatureC: 23),
              HourlyWindSlot(hourLabel: '19ч', kts: 12, gustKts: 15, dir: 'E', flowDeg: 265, waveMeters: '0.4', temperatureC: 20),
            ]),
          ],
        ),
        createdAtUtc: now.subtract(const Duration(days: 120)),
      ),
      Spot(
        id: 's4',
        name: 'Крапец / Шабла',
        shortName: 'Крапец',
        country: 'България',
        region: 'Добрич',
        latitude: 43.65,
        longitude: 28.57,
        waterType: WaterTypeInfo.waves,
        bestWindDirections: 'N, NE, E',
        sports: const ['Кайт', 'Уиндсърф', 'Уингфойл'],
        vtmisStationId: 'shabla',
        liveWind: '22 kts NE',
        onWater: 8,
        sessionsCount: 47,
        description:
            'Див плаж над 6 км с плитък вход и чисти вълни при североизточен вятър.',
      ),
      Spot(
        id: 'bg_pomorie',
        name: 'Поморие (Косата)',
        shortName: 'Поморие',
        country: 'България',
        region: 'Бургас',
        latitude: 42.56,
        longitude: 27.64,
        waterType: WaterTypeInfo.mixed,
        bestWindDirections: 'NE, E, SE',
        sports: const ['Кайт', 'Уиндсърф', 'Уингфойл'],
        vtmisStationId: 'pomorie',
        liveWind: '23 kts NE',
        onWater: 13,
        sessionsCount: 118,
        description:
            'Топ спот с надеждна лятна термика, плитки зони и изградена кайт инфраструктура.',
      ),
      Spot(
        id: 'bg_varna_asparuhovo',
        name: 'Варна — Аспарухово',
        shortName: 'Варна',
        country: 'България',
        region: 'Варна',
        latitude: 43.18,
        longitude: 27.90,
        waterType: WaterTypeInfo.mixed,
        bestWindDirections: 'NE, E',
        sports: const ['Кайт', 'Уиндсърф', 'Уингфойл', 'Сърф'],
        vtmisStationId: 'varna',
        liveWind: '21 kts ENE',
        onWater: 7,
        sessionsCount: 84,
        description:
            'Градски плаж за кайт, уингфойл и сърф при източни и североизточни ветрове.',
      ),
      Spot(
        id: 'bg_shkorpilovtsi',
        name: 'Шкорпиловци',
        shortName: 'Шкорпиловци',
        country: 'България',
        region: 'Варна',
        latitude: 42.96,
        longitude: 27.89,
        waterType: WaterTypeInfo.waves,
        bestWindDirections: 'NE, E, NW',
        sports: const ['Кайт', 'Уиндсърф', 'Уингфойл', 'Сърф'],
        vtmisStationId: 'emine',
        liveWind: '25 kts NE',
        onWater: 6,
        sessionsCount: 61,
        description: '12+ км див пясъчен плаж с открити вълни и огромно пространство.',
      ),
      Spot(
        id: 'bg_durankulak',
        name: 'Дуранкулак',
        shortName: 'Дуранкулак',
        country: 'България',
        region: 'Добрич',
        latitude: 43.69,
        longitude: 28.56,
        waterType: WaterTypeInfo.mixed,
        bestWindDirections: 'NE, E, SE',
        sports: const ['Кайт', 'Уиндсърф', 'Уингфойл'],
        vtmisStationId: 'shabla',
        liveWind: '22 kts NE',
        onWater: 3,
        sessionsCount: 28,
        description: 'Най-северният широк див плаж в България, чиста вода и простор.',
      ),
      Spot(
        id: 'bg_shabla',
        name: 'Шабла (Фар)',
        shortName: 'Шабла',
        country: 'България',
        region: 'Добрич',
        latitude: 43.54,
        longitude: 28.60,
        waterType: WaterTypeInfo.waves,
        bestWindDirections: 'N, NE, E',
        sports: const ['Кайт', 'Уиндсърф', 'Уингфойл', 'Сърф'],
        vtmisStationId: 'shabla',
        liveWind: '22 kts NE',
        onWater: 4,
        sessionsCount: 34,
        description: 'Открит морски спот за напреднали със силни ветрове и вълни.',
      ),
      Spot(
        id: 'bg_bolata',
        name: 'Болата / Калиакра',
        shortName: 'Болата',
        country: 'България',
        region: 'Каварна',
        latitude: 43.38,
        longitude: 28.47,
        waterType: WaterTypeInfo.flat,
        bestWindDirections: 'N, NE',
        sports: const ['Уингфойл', 'SUP / Каяк'],
        vtmisStationId: 'kaliakra',
        liveWind: '24 kts NE',
        onWater: 1,
        sessionsCount: 19,
        description: 'Закътан залив с бистра вода — идеален за SUP, каяк и уингфойл.',
      ),
      Spot(
        id: 'bg_balchik',
        name: 'Балчик / Албена',
        shortName: 'Балчик',
        country: 'България',
        region: 'Добрич',
        latitude: 43.40,
        longitude: 28.16,
        waterType: WaterTypeInfo.mixed,
        bestWindDirections: 'NE, E',
        sports: const ['Уиндсърф', 'Уингфойл', 'SUP / Каяк'],
        vtmisStationId: 'balchik',
        liveWind: '18 kts ENE',
        onWater: 1,
        sessionsCount: 24,
        description: 'Спокоен залив за уиндсърф, уингфойл, ветроходство и SUP.',
      ),
      Spot(
        id: 'bg_kazashko',
        name: 'Казашко (Варненско езеро)',
        shortName: 'Казашко',
        country: 'България',
        region: 'Варна',
        latitude: 43.19,
        longitude: 27.82,
        waterType: WaterTypeInfo.flat,
        bestWindDirections: 'E термичен',
        sports: const ['Кайт', 'Уиндсърф', 'Уингфойл'],
        vtmisStationId: 'varna',
        liveWind: '21 kts ENE',
        onWater: 3,
        sessionsCount: 31,
        description: 'Плоска вода на Варненското езеро при термичен източен вятър.',
      ),
      Spot(
        id: 'bg_kamchia',
        name: 'Камчия',
        shortName: 'Камчия',
        country: 'България',
        region: 'Варна',
        latitude: 43.02,
        longitude: 27.89,
        waterType: WaterTypeInfo.mixed,
        bestWindDirections: 'NE, E',
        sports: const ['Кайт', 'Уиндсърф', 'Уингфойл', 'SUP / Каяк'],
        vtmisStationId: 'varna',
        liveWind: '21 kts ENE',
        onWater: 1,
        sessionsCount: 22,
        description: 'Широк плаж до резервата + спокойно каране с каяк и SUP по реката.',
      ),
      Spot(
        id: 'bg_byala',
        name: 'Бяла / Карадере',
        shortName: 'Карадере',
        country: 'България',
        region: 'Варна',
        latitude: 42.89,
        longitude: 27.89,
        waterType: WaterTypeInfo.waves,
        bestWindDirections: 'NE, E',
        sports: const ['Кайт', 'Уингфойл', 'Сърф'],
        vtmisStationId: 'emine',
        liveWind: '25 kts NE',
        onWater: 3,
        sessionsCount: 18,
        description: 'Див бряг между Бяла и Горица за уингфойл, сърф и опитни кайтъри.',
      ),
      Spot(
        id: 'bg_irakli',
        name: 'Обзор / Иракли',
        shortName: 'Иракли',
        country: 'България',
        region: 'Бургас',
        latitude: 42.75,
        longitude: 27.89,
        waterType: WaterTypeInfo.waves,
        bestWindDirections: 'NE, E',
        sports: const ['Кайт', 'Уингфойл', 'Сърф'],
        vtmisStationId: 'emine',
        liveWind: '25 kts NE',
        onWater: 3,
        sessionsCount: 27,
        description: 'Защитен див плаж с чисти вълни за независими райдъри.',
      ),
      Spot(
        id: 'bg_nesebar',
        name: 'Несебър / Равда',
        shortName: 'Несебър',
        country: 'България',
        region: 'Бургас',
        latitude: 42.65,
        longitude: 27.71,
        waterType: WaterTypeInfo.mixed,
        bestWindDirections: 'NE, E',
        sports: const ['Уиндсърф', 'Уингфойл', 'Кайт'],
        vtmisStationId: 'nesebar',
        liveWind: '22 kts NE',
        onWater: 3,
        sessionsCount: 38,
        description: 'Заливи около Несебър и Равда за уиндсърф, уингфойл и извънсезонен кайт.',
      ),
      Spot(
        id: 'bg_sarafovo',
        name: 'Сарафово',
        shortName: 'Сарафово',
        country: 'България',
        region: 'Бургас',
        latitude: 42.55,
        longitude: 27.52,
        waterType: WaterTypeInfo.chop,
        bestWindDirections: 'NE, E, SE, S',
        sports: const ['Кайт', 'Уиндсърф', 'Уингфойл'],
        vtmisStationId: 'burgas',
        liveWind: '25 kts NE',
        onWater: 4,
        sessionsCount: 54,
        description: 'Удобен бургаски спот за бързи сесии след работа.',
      ),
      Spot(
        id: 'bg_burgas_north',
        name: 'Бургас — Северен плаж',
        shortName: 'Бургас',
        country: 'България',
        region: 'Бургас',
        latitude: 42.50,
        longitude: 27.49,
        waterType: WaterTypeInfo.mixed,
        bestWindDirections: 'NE, E, SE',
        sports: const ['Кайт', 'Уиндсърф', 'Уингфойл', 'Сърф'],
        vtmisStationId: 'burgas',
        liveWind: '25 kts NE',
        onWater: 6,
        sessionsCount: 73,
        description: 'Дълга пясъчна ивица край Солниците за кайт, уинг и сърф.',
      ),
      Spot(
        id: 'bg_kavatsi',
        name: 'Каваци / Смокиня',
        shortName: 'Каваци',
        country: 'България',
        region: 'Созопол',
        latitude: 42.40,
        longitude: 27.70,
        waterType: WaterTypeInfo.mixed,
        bestWindDirections: 'NE, E',
        sports: const ['Кайт', 'Сърф', 'Уингфойл', 'SUP / Каяк'],
        vtmisStationId: null,
        liveWind: '19 kts W',
        onWater: 1,
        sessionsCount: 29,
        description: 'Залив южно от Созопол с приятна вълна за сърф, уинг и SUP.',
      ),
      Spot(
        id: 'bg_arkutino',
        name: 'Аркутино / Алепу',
        shortName: 'Аркутино',
        country: 'България',
        region: 'Созопол',
        latitude: 42.33,
        longitude: 27.73,
        waterType: WaterTypeInfo.mixed,
        bestWindDirections: 'NE, E',
        sports: const ['Кайт', 'Уингфойл', 'Сърф'],
        vtmisStationId: 'burgas',
        liveWind: '25 kts NE',
        onWater: 1,
        sessionsCount: 21,
        description: 'Дълъг и широк природен плаж с чиста вода.',
      ),
      Spot(
        id: 'bg_primorsko',
        name: 'Приморско (Перла)',
        shortName: 'Приморско',
        country: 'България',
        region: 'Приморско',
        latitude: 42.27,
        longitude: 27.76,
        waterType: WaterTypeInfo.mixed,
        bestWindDirections: 'NE, E',
        sports: const ['Кайт', 'Уиндсърф', 'Уингфойл', 'SUP / Каяк'],
        vtmisStationId: 'burgas',
        liveWind: '25 kts NE',
        onWater: 3,
        sessionsCount: 36,
        description: 'Южният плаж и Перла предлагат добри условия за обучение и вълни.',
      ),
      Spot(
        id: 'bg_lozenets',
        name: 'Корал / Лозенец',
        shortName: 'Лозенец',
        country: 'България',
        region: 'Царево',
        latitude: 42.21,
        longitude: 27.80,
        waterType: WaterTypeInfo.mixed,
        bestWindDirections: 'NE, E, SE',
        sports: const ['Кайт', 'Уиндсърф', 'Уингфойл', 'Сърф'],
        vtmisStationId: 'burgas',
        liveWind: '25 kts NE',
        onWater: 4,
        sessionsCount: 44,
        description: 'Корал е широк за кайт, а Лозенец е класика за сърф и уингфойл.',
      ),
      Spot(
        id: 'bg_arapya',
        name: 'Арапя',
        shortName: 'Арапя',
        country: 'България',
        region: 'Царево',
        latitude: 42.19,
        longitude: 27.83,
        waterType: WaterTypeInfo.waves,
        bestWindDirections: 'NE, E, SE',
        sports: const ['Уиндсърф', 'Уингфойл', 'Сърф', 'Кайт'],
        vtmisStationId: 'burgas',
        liveWind: '25 kts NE',
        onWater: 3,
        sessionsCount: 52,
        description: 'Легендарен сърф залив с активна уиндсърф и сърф сцена.',
      ),
      Spot(
        id: 'bg_tsarevo',
        name: 'Царево — Нестинарка',
        shortName: 'Нестинарка',
        country: 'България',
        region: 'Царево',
        latitude: 42.16,
        longitude: 27.86,
        waterType: WaterTypeInfo.mixed,
        bestWindDirections: 'NE, E',
        sports: const ['Уиндсърф', 'Уингфойл', 'Сърф', 'SUP / Каяк'],
        vtmisStationId: 'burgas',
        liveWind: '25 kts NE',
        onWater: 1,
        sessionsCount: 25,
        description: 'Популярен залив за уиндсърф училища, уингфойл и сърф.',
      ),
      Spot(
        id: 'bg_varvara',
        name: 'Варвара / Ахтопол',
        shortName: 'Варвара',
        country: 'България',
        region: 'Царево',
        latitude: 42.12,
        longitude: 27.91,
        waterType: WaterTypeInfo.waves,
        bestWindDirections: 'NE, E, S',
        sports: const ['Сърф', 'SUP / Каяк'],
        vtmisStationId: 'burgas',
        liveWind: '25 kts NE',
        onWater: 1,
        sessionsCount: 16,
        description: 'Скалисти заливи за сърф и SUP — не е подходящ за кайтсърф.',
      ),
      Spot(
        id: 'bg_sinemorets',
        name: 'Синеморец (Велека)',
        shortName: 'Синеморец',
        country: 'България',
        region: 'Царево',
        latitude: 42.06,
        longitude: 27.97,
        waterType: WaterTypeInfo.waves,
        bestWindDirections: 'NE, E',
        sports: const ['Кайт', 'Сърф', 'SUP / Каяк'],
        vtmisStationId: 'burgas',
        liveWind: '25 kts NE',
        onWater: 3,
        sessionsCount: 23,
        description: 'Див плаж при устието на река Велека — за опитни кайтъри и сърфисти.',
      ),
      Spot(
        id: 'bg_pyasachnik',
        name: 'Язовир Пясъчник',
        shortName: 'Пясъчник',
        country: 'България',
        region: 'Пловдив',
        latitude: 42.40,
        longitude: 24.58,
        waterType: WaterTypeInfo.flat,
        bestWindDirections: 'NW, W, NE',
        sports: const ['Кайт', 'Уиндсърф', 'Уингфойл'],
        vtmisStationId: null,
        liveWind: '17 kts NW',
        onWater: 4,
        sessionsCount: 64,
        description: 'Най-ветровитият вътрешен язовир в България за кайт, уиндсърф и уингфойл.',
      ),
      Spot(
        id: 'bg_iskar',
        name: 'Язовир Искър',
        shortName: 'Яз. Искър',
        country: 'България',
        region: 'София',
        latitude: 42.45,
        longitude: 23.59,
        waterType: WaterTypeInfo.flat,
        bestWindDirections: 'NW, E, Термичен',
        sports: const ['Уиндсърф', 'Уингфойл', 'Кайт', 'SUP / Каяк'],
        vtmisStationId: null,
        liveWind: '15 kts NW',
        onWater: 6,
        sessionsCount: 89,
        description: 'Главният ветроходен и сърф център край София с активни клубове.',
      ),
      Spot(
        id: 'bg_ognyanovo',
        name: 'Язовир Огняново',
        shortName: 'Огняново',
        country: 'България',
        region: 'Елин Пелин',
        latitude: 42.62,
        longitude: 23.75,
        waterType: WaterTypeInfo.flat,
        bestWindDirections: 'W, NW, E',
        sports: const ['Уиндсърф', 'Уингфойл', 'SUP / Каяк'],
        vtmisStationId: null,
        liveWind: '14 kts WNW',
        onWater: 1,
        sessionsCount: 33,
        description: 'Спокоен язовир на 35 мин от София за уиндсърф, уингфойл и SUP.',
      ),
      Spot(
        id: 'bg_jrebchevo',
        name: 'Язовир Жребчево',
        shortName: 'Жребчево',
        country: 'България',
        region: 'Сливен / Ст. Загора',
        latitude: 42.60,
        longitude: 25.88,
        waterType: WaterTypeInfo.flat,
        bestWindDirections: 'W, NW, E',
        sports: const ['Уиндсърф', 'Уингфойл', 'Кайт', 'SUP / Каяк'],
        vtmisStationId: null,
        liveWind: '16 kts NW',
        onWater: 1,
        sessionsCount: 21,
        description: 'Открита водна площ за ветровити фронтове, уингфойл и кайт.',
      ),
      Spot(
        id: 'bg_batak',
        name: 'Язовир Батак / Доспат',
        shortName: 'Батак',
        country: 'България',
        region: 'Родопи',
        latitude: 41.98,
        longitude: 24.16,
        waterType: WaterTypeInfo.flat,
        bestWindDirections: 'Следобеден бриз',
        sports: const ['Уиндсърф', 'SUP / Каяк'],
        vtmisStationId: null,
        liveWind: '12 kts SW',
        onWater: 1,
        sessionsCount: 26,
        description: 'Родопски язовири на над 1100 м за ветроходство, уиндсърф, каяк и SUP.',
      ),
      Spot(
        id: 'bg_kardzhali',
        name: 'Язовир Кърджали',
        shortName: 'Кърджали',
        country: 'България',
        region: 'Родопи',
        latitude: 41.64,
        longitude: 25.31,
        waterType: WaterTypeInfo.flat,
        bestWindDirections: 'Южен бриз',
        sports: const ['Уингфойл', 'SUP / Каяк'],
        vtmisStationId: null,
        liveWind: '11 kts S',
        onWater: 1,
        sessionsCount: 18,
        description: 'Дълги фиордоподобни ръкави за каяк, SUP и уингфойл.',
      ),
      Spot(
        id: 'bg_wake_kazichene',
        name: 'Хидропарк Казичене',
        shortName: 'Казичене',
        country: 'България',
        region: 'София',
        latitude: 42.65,
        longitude: 23.45,
        waterType: WaterTypeInfo.flat,
        bestWindDirections: 'Без зависимост от вятър',
        sports: const ['Уейк', 'Уингфойл', 'SUP / Каяк'],
        vtmisStationId: null,
        liveWind: 'Кабел лифт отворен',
        onWater: 4,
        sessionsCount: 77,
        description: '930 м кръгов уейкборд лифт край София + уингфойл стартове и SUP.',
      ),
      Spot(
        id: 'bg_wake_burgas',
        name: 'Wake Park Burgas',
        shortName: 'Уейк Бургас',
        country: 'България',
        region: 'Ченгене скеле',
        latitude: 42.44,
        longitude: 27.51,
        waterType: WaterTypeInfo.flat,
        bestWindDirections: 'Закътан залив',
        sports: const ['Уейк', 'SUP / Каяк'],
        vtmisStationId: 'burgas',
        liveWind: '24 kts NE (залив)',
        onWater: 3,
        sessionsCount: 41,
        description: 'Най-големият 5-стълбов кабелен уейк парк в България (~592 м).',
      ),
      Spot(
        id: 'bg_wake_welldoers',
        name: 'Wake Park Welldoers (Пловдив)',
        shortName: 'Уейк Пловдив',
        country: 'България',
        region: 'Калековец',
        latitude: 42.22,
        longitude: 24.81,
        waterType: WaterTypeInfo.flat,
        bestWindDirections: 'Кабел парк',
        sports: const ['Уейк'],
        vtmisStationId: null,
        liveWind: 'Rookie & Pro линии',
        onWater: 1,
        sessionsCount: 29,
        description: 'Специално изграден кабелен басейн с препятствия близо до Пловдив.',
      ),
      Spot(
        id: 'bg_wake_varna',
        name: 'WakePark Varna',
        shortName: 'Уейк Варна',
        country: 'България',
        region: 'Варна',
        latitude: 43.20,
        longitude: 27.91,
        waterType: WaterTypeInfo.flat,
        bestWindDirections: 'Кабел парк',
        sports: const ['Уейк'],
        vtmisStationId: 'varna',
        liveWind: '21 kts ENE',
        onWater: 1,
        sessionsCount: 24,
        description: 'Кабелен уейк парк на Северното Черноморие.',
      ),
      Spot(
        id: 'bg_struma',
        name: 'Река Струма (Кресна)',
        shortName: 'Струма',
        country: 'България',
        region: 'Благоевград',
        latitude: 41.78,
        longitude: 23.15,
        waterType: WaterTypeInfo.mixed,
        bestWindDirections: 'Речен спот',
        sports: const ['SUP / Каяк'],
        vtmisStationId: null,
        liveWind: 'Ниво оптимално',
        onWater: 1,
        sessionsCount: 35,
        description: 'Водещ център в България за рафтинг и бързоводен каяк.',
      ),
      Spot(
        id: 's3',
        name: 'Лимнос (Керос)',
        shortName: 'Лимнос',
        country: 'Гърция',
        region: 'Остров Лимнос',
        latitude: 39.90,
        longitude: 25.37,
        waterType: WaterTypeInfo.mixed,
        bestWindDirections: 'NE мелтеми',
        sports: const ['Кайт', 'Уиндсърф', 'Уингфойл'],
        vtmisStationId: null,
        liveWind: '26 kts NNE',
        onWater: 6,
        sessionsCount: 98,
        description: 'Три зони в един залив — равна вода вляво и чисти вълни в средата.',
      ),
      Spot(
        id: 's2',
        name: 'Гьокова (Akyaka)',
        shortName: 'Гьокова',
        country: 'Турция',
        region: 'Мугла',
        latitude: 37.04,
        longitude: 28.32,
        waterType: WaterTypeInfo.flat,
        bestWindDirections: 'SW термичен',
        sports: const ['Кайт', 'Уингфойл'],
        vtmisStationId: null,
        liveWind: '19 kts SW',
        onWater: 4,
        sessionsCount: 215,
        description: 'Плитка лагуна с постоянен следобеден термичен вятър от май до октомври.',
      ),
    ];
  }
}
