import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kite_social_app/main.dart';
import 'package:kite_social_app/screens/home_screen.dart';
import 'package:kite_social_app/screens/spots_tab.dart';
import 'package:kite_social_app/services/api_service.dart';
import 'package:kite_social_app/state/app_state.dart';
import 'package:kite_social_app/theme/pwrzone_theme.dart';
import 'package:kite_social_app/utils/wind_math.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppState().setThemeMode(ThemeMode.dark);
    await AppState().logout();
  });

  group('WindMath & Wind Scale unit tests', () {
    test('flowRotDeg rotates downwind in 0..359 range', () {
      expect(WindMath.flowRotDeg(225), 45);
      expect(WindMath.flowRotDeg(180), 0);
      expect(WindMath.flowRotDeg(0), 180);
    });

    test('isDirAllowed detects working directions and offshore', () {
      expect(WindMath.isDirAllowed('NE, E, SE', 'NE'), isTrue);
      expect(WindMath.isDirAllowed('NE, E, SE', 'ENE'), isTrue);
      expect(WindMath.isDirAllowed('NE, E', 'W'), isFalse);
      expect(WindMath.isDirAllowed('Кабел парк', 'NE'), isNull);
    });

    test('computeKiteFit selects best kite from quiver and rejects offshore', () {
      final goodFit = computeKiteFit(
        kts: 24,
        dir: 'NE',
        deg: 225,
        live: true,
        bestWindDirections: 'NE, E, SE',
        sports: const ['Кайт', 'Уиндсърф'],
        quiver: const [9, 12],
      );
      expect(goodFit.pickKite, 9);
      expect(goodFit.isOffshore, isFalse);
      expect(goodFit.score, greaterThanOrEqualTo(75));
      expect(goodFit.label, 'Отлично');

      final offshoreFit = computeKiteFit(
        kts: 19,
        dir: 'W',
        deg: 90,
        live: false,
        bestWindDirections: 'NE, E',
        sports: const ['Кайт'],
        quiver: const [9, 12],
      );
      expect(offshoreFit.isOffshore, isTrue);
      expect(offshoreFit.score, 0);
      expect(offshoreFit.label, 'Не става');
    });

    test('windColor differentiates dark and light readability palettes', () {
      expect(windColor(10, Brightness.dark), windColor(10, Brightness.light));
      expect(
        windColor(24, Brightness.dark),
        isNot(equals(windColor(24, Brightness.light))),
      );
      expect(
        windColor(24, Brightness.dark),
        isNot(equals(PwrZonePalette.dark.accent)),
      );
    });

    test('haversineKm and formatDistanceLabel compute Bulgarian drive estimates', () {
      final km = WindMath.haversineKm(42.50, 27.47, 42.41, 27.64);
      expect(km, inInclusiveRange(15, 22));
      expect(WindMath.formatDistanceLabel(km, 'България'), contains('мин'));
      expect(WindMath.formatDistanceLabel(320, 'Гърция'), '320 км');
    });
  });

  testWidgets('PwrZoneApp renders LoginScreen with brand, Вход, Forgot password and Register switch',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PwrZoneApp());
    await tester.pump();

    expect(find.text('PWR'), findsOneWidget);
    expect(find.text('ZONE'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Вход'), findsOneWidget);
    expect(find.text('Забравена парола?'), findsOneWidget);
    expect(find.text('Нямате профил? Регистрирайте се'), findsOneWidget);
  });

  testWidgets('Toggling to Register mode reveals SkillLevel chips and Регистрация button',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PwrZoneApp());
    await tester.pump();

    final toggleFinder = find.text('Нямате профил? Регистрирайте се');
    await tester.ensureVisible(toggleFinder);
    await tester.tap(toggleFinder);
    await tester.pumpAndSettle();

    expect(find.text('Начинаещ'), findsOneWidget);
    expect(find.text('Средно ниво'), findsOneWidget);
    expect(find.text('Напреднал'), findsOneWidget);
    expect(find.text('Профи'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Регистрация'), findsOneWidget);
  });

  testWidgets('v3 Feed shows Conditions Hero, Сега на вода, Club Safety pin, and ComposeSheet',
      (WidgetTester tester) async {
    await AppState().enterDemoMode();

    await tester.pumpWidget(
      MaterialApp(
        theme: PwrZoneTheme.darkTheme,
        home: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Conditions Hero Card & On Water Strip
    expect(find.text('Къмпинг Градина'), findsAtLeastNWidgets(1));
    expect(find.text('9-ката'), findsOneWidget);
    expect(find.text('СЕГА НА ВОДА'), findsOneWidget);
    expect(find.text('Важно от клуба · до 18:30 ч.'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('За теб'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('За теб'), findsOneWidget);
    expect(find.text('Моите спотове'), findsOneWidget);
    expect(find.text('Следвани'), findsOneWidget);

    // Scroll back up to tap top-right (+) button for ComposeSheet
    await tester.drag(find.byType(ListView).first, const Offset(0, 400));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();

    expect(find.text('Нов пост'), findsOneWidget);
    expect(find.text('Пост + Сесия'), findsOneWidget);

    await tester.tap(find.text('Пост + Сесия'));
    await tester.pumpAndSettle();
    expect(find.text('Нов пост + Сесия'), findsOneWidget);
    expect(find.text('TwinTip'), findsOneWidget);
    expect(find.text('WOO скок'), findsOneWidget);
  });

  testWidgets('v3 Spots shows Best Today, Kavatsi offshore warning, Compare table, Sport filter, and SpotDetail Forecast',
      (WidgetTester tester) async {
    await AppState().enterDemoMode();

    await tester.pumpWidget(
      MaterialApp(
        theme: PwrZoneTheme.darkTheme,
        home: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Спотове'));
    await tester.pumpAndSettle();

    expect(find.text('НАЙ-ДОБРЕ ДНЕС'), findsOneWidget);
    expect(find.text('ЛЮБИМИ · ПРОГНОЗА'), findsOneWidget);
    expect(find.textContaining('Избягвай днес: Каваци'), findsOneWidget);

    final spotsScrollable = find
        .descendant(
          of: find.byType(SpotsTab),
          matching: find.byType(Scrollable),
        )
        .first;

    // Sport filter to Уейк shows 4 wake parks + Community Chat card
    await tester.tap(find.text('Уейк'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('ВСИЧКИ ЛОКАЦИИ (4)'),
      250,
      scrollable: spotsScrollable,
    );
    expect(find.text('ВСИЧКИ ЛОКАЦИИ (4)'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Общност: България'),
      250,
      scrollable: spotsScrollable,
    );
    expect(find.text('Общност: България'), findsOneWidget);

    // Jump back to top, reset sport filter to Всички, and open Крапец / Шабла -> Прогноза
    tester.state<ScrollableState>(spotsScrollable).position.jumpTo(0);
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(of: find.byType(SpotsTab), matching: find.text('Всички')),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find
          .descendant(
            of: find.byType(SpotsTab),
            matching: find.text('Крапец / Шабла'),
          )
          .first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Прогноза'), findsOneWidget);
    expect(find.text('Клуб'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('VTMIS Шабла'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('VTMIS Шабла'), findsOneWidget);
    expect(find.text('Обнови'), findsOneWidget);
  });

  testWidgets('Market renders EUR pricing and Profile switches Beach Light mode',
      (WidgetTester tester) async {
    await AppState().enterDemoMode();

    await tester.pumpWidget(const PwrZoneApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Пазар'));
    await tester.pumpAndSettle();
    expect(find.text('Нова обява'), findsOneWidget);
    expect(find.text('945 €'), findsOneWidget);

    await tester.tap(find.text('Профил'));
    await tester.pumpAndSettle();
    expect(find.text('Светъл плажен режим'), findsOneWidget);
    expect(AppState().themeMode, ThemeMode.dark);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(AppState().themeMode, ThemeMode.light);

    await tester.scrollUntilVisible(
      find.text('Моите клубове'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Моите клубове'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Моите сесии'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Моите сесии'), findsOneWidget);
  });

  test('ApiService.extractErrorMessage parses RFC 7807 ProblemDetails cleanly', () {
    const validationBody =
        '{"title":"One or more validation errors occurred.","status":400,"errors":{"Email":["Invalid email address."]}}';
    expect(
      ApiService.extractErrorMessage(400, validationBody),
      'Invalid email address.',
    );

    const detailBody =
        '{"title":"External login is not configured","detail":"Set GOOGLE_CLIENT_ID to enable.","status":501}';
    expect(
      ApiService.extractErrorMessage(501, detailBody),
      'Set GOOGLE_CLIENT_ID to enable.',
    );

    expect(
      ApiService.extractErrorMessage(423, '{}'),
      contains('заключен'),
    );
    expect(
      ApiService.extractErrorMessage(429, '{}'),
      contains('Твърде много опити'),
    );
  });
}
