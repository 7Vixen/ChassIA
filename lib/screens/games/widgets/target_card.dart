import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/game_target.dart';
import '../../../widgets/botanical_art.dart';
import '../../../widgets/paper_texture.dart';

/// Fiche de la cible à photographier (vignette de carnet botanique), avec
/// difficulté, points potentiels et bouton « Changer d'objet ».
class TargetCard extends StatelessWidget {
  const TargetCard({
    super.key,
    required this.target,
    required this.skipsRemaining,
    required this.skipPenalty,
    this.onSkip,
    this.skipping = false,
    this.compact = false,
  });

  final GameTarget target;
  final int skipsRemaining;
  final int skipPenalty;
  final VoidCallback? onSkip;
  final bool skipping;
  final bool compact;

  static const Map<String, String> _difficultyLabels = <String, String>{
    'easy': 'Facile',
    'medium': 'Moyen',
    'hard': 'Difficile',
  };

  String get _difficultyLabel =>
      _difficultyLabels[target.difficulty] ?? 'Facile';

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool canSkip = skipsRemaining > 0 && !skipping;

    final Color difficultyColor = switch (target.difficulty) {
      'hard' => scheme.error,
      'medium' => AppColors.warning,
      _ => AppColors.success,
    };

    return Semantics(
      container: true,
      label:
          'Objet cible : ${target.name}. Difficulté $_difficultyLabel. '
          'Jusqu’à ${target.potentialPoints} points.',
      child:
          Container(
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: scheme.outline),
                  boxShadow: AppShadows.soft,
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: <Widget>[
                    Positioned(
                      right: -16,
                      bottom: -42,
                      child: BotanicalArt(
                        motif: BotanicalMotif.sprig,
                        size: 120,
                        opacity: 0.4,
                      ),
                    ),
                    const Positioned.fill(child: PaperGrain()),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.sm),
                                decoration: BoxDecoration(
                                  color: scheme.primary,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: scheme.tertiary.withValues(
                                      alpha: 0.5,
                                    ),
                                  ),
                                ),
                                child: Icon(
                                  Icons.center_focus_strong_outlined,
                                  size: 22,
                                  color: scheme.onPrimary,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'Trouve :',
                                      style: AppTypography.monoLabel(
                                        theme.textTheme,
                                        color: scheme.onSurfaceVariant,
                                        fontSize: 10,
                                      ),
                                    ),
                                    Text(
                                      'Objet de la manche',
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ],
                                ),
                              ),
                              _Pill(
                                icon: Icons.auto_awesome,
                                label: '${target.potentialPoints} pts',
                                background: scheme.primaryContainer,
                                foreground: scheme.onPrimaryContainer,
                              ),
                            ],
                          ),
                          SizedBox(
                            height: compact ? AppSpacing.xs : AppSpacing.sm,
                          ),
                          Text(
                            target.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style:
                                (compact
                                        ? theme.textTheme.headlineSmall
                                        : theme.textTheme.headlineLarge)
                                    ?.copyWith(
                                      color: scheme.onSurface,
                                      fontWeight: FontWeight.w600,
                                    ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              _Pill(
                                icon: Icons.speed_rounded,
                                label: _difficultyLabel,
                                background: difficultyColor.withValues(
                                  alpha: 0.16,
                                ),
                                foreground: difficultyColor,
                              ),
                              _Pill(
                                icon: Icons.bolt_rounded,
                                label: 'Base ${target.basePoints} pts',
                                background: scheme.surfaceContainerHighest,
                                foreground: scheme.onSurfaceVariant,
                              ),
                              if (!compact)
                                Text(
                                  'Points calculés par le serveur',
                                  style: AppTypography.monoLabel(
                                    theme.textTheme,
                                    color: scheme.onSurfaceVariant,
                                    fontSize: 9,
                                  ),
                                ),
                            ],
                          ),
                          if (!compact) ...<Widget>[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              skipsRemaining > 0
                                  ? 'Changer d’objet coûte $skipPenalty pts.'
                                  : 'Plus aucun changement d’objet disponible.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Tooltip(
                              message: skipsRemaining > 0
                                  ? 'Nouvel objet aléatoire (−$skipPenalty pts)'
                                  : 'Limite de changements atteinte',
                              child: OutlinedButton.icon(
                                onPressed: canSkip ? onSkip : null,
                                icon: skipping
                                    ? SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: scheme.secondary,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.swap_horiz_rounded,
                                        size: 20,
                                      ),
                                label: Text(
                                  'Changer d’objet ($skipsRemaining)',
                                ),
                              ),
                            ),
                          ] else if (skipsRemaining > 0) ...<Widget>[
                            const SizedBox(height: AppSpacing.xs),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: canSkip ? onSkip : null,
                                icon: const Icon(
                                  Icons.swap_horiz_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  'Changer d’objet ($skipsRemaining)',
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              )
              .animate(key: ValueKey<String>(target.label))
              .fadeIn(duration: 250.ms, curve: Curves.easeOut)
              .slideY(
                begin: 0.06,
                end: 0,
                duration: 300.ms,
                curve: Curves.easeOutCubic,
              ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs + 1,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: AppTypography.monoLabel(
              theme.textTheme,
              color: foreground,
              fontSize: 10,
            ).copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
