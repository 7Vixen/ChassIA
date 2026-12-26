import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/shell_tabs.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../models/game_result.dart';
import '../../models/round_outcome.dart';
import '../../providers/auth_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/leaderboard_provider.dart';
import '../../providers/session_provider.dart';
import 'game_play_screen.dart';
import 'widgets/result_actions.dart';
import 'widgets/result_breakdown.dart';
import 'widgets/result_burst.dart';
import 'widgets/result_stats_grid.dart';

/// Résultat plein écran d'une manche, avec détail des points et actions.
class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.outcome});

  final RoundOutcome outcome;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late final SessionProvider _session;
  bool _replaying = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _session = context.read<SessionProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.outcome.success) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.mediumImpact();
      }
      unawaited(_refreshData());
    });
  }

  Future<void> _refreshData() async {
    if (!mounted) return;
    final AuthProvider auth = context.read<AuthProvider>();
    final HistoryProvider history = context.read<HistoryProvider>();
    final LeaderboardProvider leaderboard = context.read<LeaderboardProvider>();

    try {
      // Si l'enregistrement automatique a échoué, on retente une fois.
      if (widget.outcome.success &&
          _session.result == null &&
          _session.session != null) {
        await _session.submitResult();
      }
      await Future.wait(<Future<void>>[
        auth.refreshProfile(),
        history.load(force: true),
        leaderboard.load(force: true),
      ]);
    } catch (_) {
      // Les providers exposent déjà leurs erreurs : le résultat reste
      // affichable même si l'actualisation échoue.
    }
  }

  Future<void> _replay() async {
    if (_replaying || _leaving) return;
    HapticFeedback.selectionClick();
    setState(() => _replaying = true);

    final bool started = await _session.start(
      widget.outcome.game,
      widget.outcome.category,
    );
    if (!mounted) return;

    setState(() => _replaying = false);
    if (!started) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _session.error ?? 'Impossible de relancer la partie. Réessaie.',
          ),
        ),
      );
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => GamePlayScreen(
          game: widget.outcome.game,
          category: widget.outcome.category,
        ),
      ),
    );
  }

  /// Quitte le résultat en sélectionnant explicitement l'onglet du shell.
  ///
  /// On évite `popUntil` seul : sans contrôleur d'onglets, on retomberait sur
  /// l'onglet qui était actif au lancement de la partie.
  void _goToTab(int tab) {
    if (_leaving) return;
    _leaving = true;
    HapticFeedback.selectionClick();
    _session.clear();
    ShellTabs.maybeOf(context)?.select(tab);
    Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final RoundOutcome outcome = widget.outcome;
    final bool success = outcome.success;
    final AuthProvider auth = context.watch<AuthProvider>();

    return PopScope(
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) {
          _session.clear();
        }
      },
      child: Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(
            // Lavis pastel très léger sur la feuille de papier globale.
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                success
                    ? scheme.primaryContainer.withValues(alpha: 0.45)
                    : scheme.errorContainer.withValues(alpha: 0.35),
                Colors.transparent,
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: <Widget>[
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.sm,
                      AppSpacing.md,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      children: <Widget>[
                        ResultBurst(success: success),
                        Text(
                          success ? 'Bien joué !' : 'Manche terminée',
                          style: theme.textTheme.headlineLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          outcome.message.isNotEmpty
                              ? outcome.message
                              : success
                              ? 'La cible est reconnue par l’IA.'
                              : 'La cible n’a pas été validée.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surface,
                            borderRadius: AppRadius.pillAll,
                            border: Border.all(color: scheme.outlineVariant),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.center_focus_strong_rounded,
                                size: 18,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Flexible(
                                child: Text(
                                  'Cible : ${outcome.target.name}',
                                  style: theme.textTheme.labelLarge,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        TweenAnimationBuilder<int>(
                          tween: IntTween(begin: 0, end: outcome.score),
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.easeOutCubic,
                          builder:
                              (BuildContext context, int value, Widget? child) {
                                return Text(
                                  success
                                      ? '+${Formatters.number(value)}'
                                      : '0',
                                  style: theme.textTheme.displayLarge?.copyWith(
                                    color: success
                                        ? AppColors.success
                                        : scheme.onSurface,
                                    fontFeatures: const <FontFeature>[
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                  textAlign: TextAlign.center,
                                );
                              },
                        ),
                        Text(
                          success ? 'points gagnés' : 'aucun point',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            letterSpacing: 0.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        ResultBreakdown(outcome: outcome),
                        const SizedBox(height: AppSpacing.md),
                        Selector<SessionProvider, GameResult?>(
                          selector: (
                            BuildContext context,
                            SessionProvider session,
                          ) => session.result,
                          builder:
                              (
                                BuildContext context,
                                GameResult? result,
                                Widget? child,
                              ) {
                                return ResultStatsGrid(
                                  outcome: outcome,
                                  result: result,
                                  fallbackRank: auth.user?.rank ?? 0,
                                  fallbackTotal: auth.user?.totalPoints ?? 0,
                                );
                              },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Profil, historique et classement sont actualisés '
                          'avec les valeurs du serveur.',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
                ResultActions(
                  replaying: _replaying,
                  onReplay: _replay,
                  onOtherGames: () => _goToTab(ShellTabs.games),
                  onFinish: () => _goToTab(ShellTabs.home),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
