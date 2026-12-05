import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../models/app_user.dart';
import '../../models/game.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/history_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/section_header.dart';
import '../../widgets/stat_tile.dart';
import '../games/category_screen.dart';
import '../history/history_screen.dart';
import 'widgets/home_games_section.dart';
import 'widgets/home_header.dart';
import 'widgets/home_hero_skeleton.dart';
import 'widgets/home_stats_skeleton.dart';
import 'widgets/last_games_section.dart';
import 'widgets/offline_banner.dart';
import 'widgets/points_hero_card.dart';

/// Accueil : points, rang, accès rapide aux jeux et dernières parties.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  static const double _maxContentWidth = 640;

  bool _initialLoading = true;
  bool _refreshing = false;
  bool _wasVisible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadAll(initial: true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // ModalRoute est un InheritedWidget : ce callback est déclenché quand une
    // route passe au-dessus de l'accueil puis lorsqu'elle est refermée. On
    // recharge alors le profil et l'historique au retour d'une partie.
    final bool visible = ModalRoute.of(context)?.isCurrent ?? true;
    if (visible && !_wasVisible) {
      _scheduleRefresh();
    }
    _wasVisible = visible;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _scheduleRefresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _scheduleRefresh() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadAll(force: true);
    });
  }

  Future<void> _loadAll({bool initial = false, bool force = false}) async {
    if (!mounted || _refreshing) return;

    setState(() {
      _refreshing = true;
      if (initial) {
        _initialLoading = true;
      }
    });

    final AuthProvider auth = context.read<AuthProvider>();
    final CatalogProvider catalog = context.read<CatalogProvider>();
    final HistoryProvider history = context.read<HistoryProvider>();

    try {
      await Future.wait<void>(<Future<void>>[
        auth.refreshProfile(),
        catalog.load(force: force),
        history.load(force: force),
      ]);
    } finally {
      if (mounted) {
        setState(() {
          _refreshing = false;
          _initialLoading = false;
        });
      }
    }
  }

  Future<void> _toggleNotifications() async {
    final NotificationService service = context.read<NotificationService>();
    final ThemeData theme = Theme.of(context);
    final bool wasEnabled = service.enabled;
    HapticFeedback.selectionClick();

    if (wasEnabled) {
      await service.cancel();
    } else {
      await service.scheduleDailyReminder();
    }

    // L'état réel du service fait foi (une annulation peut échouer).
    final bool enabled = service.enabled;

    if (!mounted) return;

    final String message;
    if (wasEnabled) {
      message = enabled
          ? 'Impossible de désactiver le rappel. Réessaie.'
          : 'Rappel quotidien désactivé.';
    } else {
      message = enabled
          ? 'Rappel quotidien activé. À demain !'
          : 'Notifications indisponibles. Autorisez-les dans les paramètres '
                'Android.';
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: enabled ? theme.colorScheme.inverseSurface : null,
      ),
    );
  }

  void _openGame(Game game) {
    if (!game.available) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ce jeu sera disponible très bientôt.')),
      );
      return;
    }

    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => CategoryScreen(game: game),
      ),
    );
  }

  void _openHistory() {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const HistoryScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AuthProvider auth = context.watch<AuthProvider>();
    final CatalogProvider catalog = context.watch<CatalogProvider>();
    final HistoryProvider history = context.watch<HistoryProvider>();
    // `watch` : le service notifie les changements d'état, l'accueil et le
    // profil restent ainsi synchronisés.
    final NotificationService notifications = context
        .watch<NotificationService>();

    final AppUser? user = auth.user;
    final String fullName = user?.fullName ?? 'Joueur';
    final String initials = user?.initials ?? '?';
    final int points = user?.totalPoints ?? 0;
    final int rank = user?.rank ?? 0;

    final String? firstError = catalog.error ?? history.error ?? auth.error;
    final bool gamesLoading =
        _initialLoading || (catalog.isLoading && catalog.games.isEmpty);
    final bool historyLoading =
        _initialLoading || (history.isLoading && history.entries.isEmpty);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double horizontal = constraints.maxWidth > _maxContentWidth
                ? (constraints.maxWidth - _maxContentWidth) / 2
                : AppSpacing.md;

            return RefreshIndicator(
              onRefresh: () => _loadAll(force: true),
              color: scheme.primary,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontal,
                  AppSpacing.md,
                  horizontal,
                  AppSpacing.xxl,
                ),
                children: <Widget>[
                  HomeHeader(
                    name: fullName,
                    initials: initials,
                    notificationsEnabled: notifications.enabled,
                    onNotifications: _toggleNotifications,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (firstError != null) ...<Widget>[
                    OfflineBanner(
                      message: firstError,
                      isRetrying: _refreshing,
                      onRetry: () => _loadAll(force: true),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (_initialLoading)
                    const HomeHeroSkeleton()
                  else
                    PointsHeroCard(points: points, rank: rank),
                  const SizedBox(height: AppSpacing.md),
                  if (_initialLoading)
                    const HomeStatsSkeleton()
                  else
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: StatTile(
                            label: 'Parties jouées',
                            value: Formatters.number(history.gamesPlayed),
                            icon: Icons.sports_esports_outlined,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: StatTile(
                            label: 'Taux de réussite',
                            value: '${(history.successRate * 100).round()} %',
                            icon: Icons.track_changes_rounded,
                            accentColor: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: AppSpacing.xl),
                  const SectionHeader(
                    title: 'Jouer maintenant',
                    subtitle: 'Choisissez un jeu et lancez la chasse.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  HomeGamesSection(
                    games: catalog.games,
                    isLoading: gamesLoading,
                    error: catalog.error,
                    onRetry: () => _loadAll(force: true),
                    onOpenGame: _openGame,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  LastGamesSection(
                    entries: history.entries.take(3).toList(growable: false),
                    isLoading: historyLoading,
                    error: history.error,
                    onRetry: () => _loadAll(force: true),
                    onSeeAll: _openHistory,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
