import 'package:flutter/material.dart';

import '../../core/navigation/shell_tabs.dart';
import '../../core/theme/app_colors.dart';
import '../games/games_screen.dart';
import '../home/home_screen.dart';
import '../leaderboard/leaderboard_screen.dart';
import '../profile/profile_screen.dart';

/// Coquille principale avec la barre de navigation « bas de carnet ».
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
    final ColorScheme scheme = Theme.of(context).colorScheme;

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
          // Barre de navigation façon bas de carnet : filet papier en haut,
          // icônes fines et petit point rose sous l'onglet actif.
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: scheme.outlineVariant, width: 1),
              ),
            ),
            child: NavigationBar(
              selectedIndex: index,
              onDestinationSelected: _tabs.select,
              destinations: <NavigationDestination>[
                _destination(
                  icon: Icons.home_outlined,
                  label: 'Accueil',
                  selected: index == 0,
                ),
                _destination(
                  icon: Icons.photo_camera_outlined,
                  label: 'Jeux',
                  selected: index == 1,
                ),
                _destination(
                  icon: Icons.emoji_events_outlined,
                  label: 'Classement',
                  selected: index == 2,
                ),
                _destination(
                  icon: Icons.person_outline_rounded,
                  label: 'Profil',
                  selected: index == 3,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  NavigationDestination _destination({
    required IconData icon,
    required String label,
    required bool selected,
  }) {
    return NavigationDestination(
      icon: _JournalNavIcon(icon: icon, selected: false),
      selectedIcon: _JournalNavIcon(icon: icon, selected: true),
      label: label,
    );
  }
}

/// Icône de navigation avec le petit point rose décoratif sous l'onglet actif.
class _JournalNavIcon extends StatelessWidget {
  const _JournalNavIcon({required this.icon, required this.selected});

  final IconData icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 26,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: <Widget>[
          Icon(icon, size: 23),
          if (selected)
            Positioned(
              bottom: -7,
              child: Container(
                width: 5,
                height: 5,
                decoration: const BoxDecoration(
                  color: AppColors.pink,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
