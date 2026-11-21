import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/pwrzone_widgets.dart';
import 'feed_tab.dart';
import 'log_session_tab.dart';
import 'login_screen.dart';
import 'market_tab.dart';
import 'notifications_screen.dart';
import 'profile_tab.dart';
import 'spots_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AppState _state = AppState();
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const FeedTab(),
      const SpotsTab(),
      LogSessionTab(onSessionSaved: () => setState(() => _currentIndex = 0)),
      const MarketTab(),
      const ProfileTab(),
    ];

    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        final unreadCount = _state.unreadNotificationsCount;
        return Scaffold(
          appBar: AppBar(
            title: const PwrZoneBrandMark(fontSize: 18),
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(height: 1),
            ),
            actions: [
              if (_state.isDemoMode)
                const Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: VerifiedClubBadge(
                    label: 'ДЕМО',
                    color: PwrZoneColors.clubGold,
                    icon: Icons.offline_bolt_outlined,
                  ),
                ),
              IconButton(
                tooltip: 'Известия',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const NotificationsScreen(),
                  ),
                ),
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.notifications_outlined),
                    if (unreadCount > 0)
                      Positioned(
                        right: -5,
                        top: -4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: PwrZoneColors.errorRose,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          constraints: const BoxConstraints(minWidth: 16),
                          child: Text(
                            unreadCount > 99 ? '99+' : '$unreadCount',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: PwrZoneColors.textPrimary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Изход',
                icon: const Icon(Icons.logout),
                onPressed: () async {
                  await _state.logout();
                  if (context.mounted) {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                  }
                },
              ),
            ],
          ),
          body: IndexedStack(index: _currentIndex, children: pages),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: PwrZoneColors.border)),
            ),
            child: NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (idx) =>
                  setState(() => _currentIndex = idx),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dynamic_feed_outlined),
                  selectedIcon: Icon(Icons.dynamic_feed),
                  label: 'Фийд',
                ),
                NavigationDestination(
                  icon: Icon(Icons.place_outlined),
                  selectedIcon: Icon(Icons.place),
                  label: 'Спотове',
                ),
                NavigationDestination(
                  icon: Icon(Icons.add_circle_outline),
                  selectedIcon: Icon(Icons.add_circle),
                  label: 'Сесия',
                ),
                NavigationDestination(
                  icon: Icon(Icons.storefront_outlined),
                  selectedIcon: Icon(Icons.storefront),
                  label: 'Пазар',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Профил',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
