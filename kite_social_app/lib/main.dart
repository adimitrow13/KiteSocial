import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'state/app_state.dart';
import 'theme/pwrzone_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppState().bootstrap();
  runApp(const PwrZoneApp());
}

class PwrZoneApp extends StatelessWidget {
  const PwrZoneApp({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = AppState();
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return MaterialApp(
          title: 'PwrZone',
          debugShowCheckedModeBanner: false,
          theme: PwrZoneTheme.lightTheme,
          darkTheme: PwrZoneTheme.darkTheme,
          themeMode: appState.themeMode,
          home: appState.isAuthenticated
              ? const HomeScreen()
              : const LoginScreen(),
        );
      },
    );
  }
}
