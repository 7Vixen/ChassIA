import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../models/game_target.dart';

/// Carte de la cible à photographier, avec difficulté, points potentiels et
/// bouton « Changer d'objet ».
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
      _ => scheme.primary,
    };

    return Semantics(
      container: true,
      label:
          'Objet cible : ${target.name}. Difficulté $_difficultyLabel. '
          'Jusqu’à ${target.potentialPoints} points.',
      child:
          Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[
                      scheme.primaryContainer.withValues(alpha: 0.7),
                      scheme.surface,
                    ],
                  ),
                  borderRadius: AppRadius.lgAll,
                  border: Border.all(color: scheme.outlineVariant),
                ),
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
                            borderRadius: AppRadius.mdAll,
                          ),
                          child: Icon(
                            Icons.center_focus_strong_rounded,
                            size: 24,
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
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  letterSpacing: 0.6,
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
                          icon: Icons.stars_rounded,
                          label: '${target.potentialPoints} pts',
                          background: scheme.surface,
                          foreground: scheme.onSurface,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      target.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          (compact
                                  ? theme.textTheme.titleLarge
                                  : theme.textTheme.headlineMedium)
                              ?.copyWith(color: scheme.onSurface),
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
                          background: difficultyColor.withValues(alpha: 0.14),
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
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: compact ? AppSpacing.sm : AppSpacing.md),
                    if (!compact)
                      Text(
                        skipsRemaining > 0
                            ? 'Changer d’objet coûte $skipPenalty pts.'
                            : 'Plus aucun changement d’objet disponible.',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    if (!compact) const SizedBox(height: AppSpacing.sm),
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
                                  color: scheme.primary,
                                ),
                              )
                            : const Icon(Icons.swap_horiz_rounded, size: 20),
                        label: Text('Changer d’objet ($skipsRemaining)'),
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
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: foreground),
          const SizedBox(width: AppSpacing.xxs),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}
