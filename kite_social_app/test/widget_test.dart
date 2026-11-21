import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kite_social_app/main.dart';
import 'package:kite_social_app/screens/home_screen.dart';
import 'package:kite_social_app/services/api_service.dart';
import 'package:kite_social_app/state/app_state.dart';
import 'package:kite_social_app/theme/pwrzone_theme.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppState().logout();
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

  testWidgets('HomeScreen renders all 5 bottom navigation destinations',
      (WidgetTester tester) async {
    await AppState().enterDemoMode();

    await tester.pumpWidget(
      MaterialApp(
        theme: PwrZoneTheme.darkTheme,
        home: const HomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Фийд'), findsOneWidget);
    expect(find.text('Спотове'), findsOneWidget);
    expect(find.text('Сесия'), findsOneWidget);
    expect(find.text('Пазар'), findsOneWidget);
    expect(find.text('Профил'), findsOneWidget);

    await tester.tap(find.text('Спотове'));
    await tester.pumpAndSettle();
    expect(find.text('Общност: България'), findsOneWidget);

    await tester.tap(find.text('Сесия'));
    await tester.pumpAndSettle();
    expect(find.text('Запиши кайт сесия'), findsOneWidget);

    await tester.tap(find.text('Пазар'));
    await tester.pumpAndSettle();
    expect(find.text('Нова обява'), findsOneWidget);

    await tester.tap(find.text('Профил'));
    await tester.pumpAndSettle();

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
