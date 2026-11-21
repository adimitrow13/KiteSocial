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
    return MaterialApp(
      title: 'PWRZONE',
      debugShowCheckedModeBanner: false,
      theme: PwrZoneTheme.darkTheme,
      home: AppState().isAuthenticated
          ? const HomeScreen()
          : const LoginScreen(),
    );
  }
}
