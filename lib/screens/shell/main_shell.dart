import 'package:flutter/material.dart';

import '../../core/navigation/shell_tabs.dart';
import '../games/games_screen.dart';
import '../home/home_screen.dart';
import '../leaderboard/leaderboard_screen.dart';
import '../profile/profile_screen.dart';

/// Coquille principale avec la barre de navigation Material 3.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const List<Widget> _screens = <Widget>[
    HomeScreen(),
    GamesScreen(),
    LeaderboardScreen(),
    ProfileScreen(),
  ];

  late final ShellTabs _tabs;
  late final bool _ownsTabs;

  @override
  void initState() {
    super.initState();
    final ShellTabs? shared = ShellTabs.maybeOf(context);
    _tabs = shared ?? ShellTabs();
    _ownsTabs = shared == null;
  }

  @override
  void dispose() {
    if (_ownsTabs) {
      _tabs.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: _tabs,
      builder: (BuildContext context, int index, Widget? child) {
        return Scaffold(
          body: IndexedStack(
            index: index,
            children: <Widget>[
              // Les onglets inactifs restent montés : on désactive leurs Hero
              // pour éviter que deux écrans (Accueil et Jeux) n'exposent le
              // même tag `game-{id}` dans la route du shell.
              for (int i = 0; i < _screens.length; i++)
                HeroMode(enabled: index == i, child: _screens[i]),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: _tabs.select,
            destinations: const <NavigationDestination>[
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Accueil',
              ),
              NavigationDestination(
                icon: Icon(Icons.photo_camera_outlined),
                selectedIcon: Icon(Icons.photo_camera_rounded),
                label: 'Jeux',
              ),
              NavigationDestination(
                icon: Icon(Icons.leaderboard_outlined),
                selectedIcon: Icon(Icons.leaderboard_rounded),
                label: 'Classement',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profil',
              ),
            ],
          ),
        );
      },
    );
  }
}
