import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/botanical_art.dart';

/// En-tête statistique de l'historique : parties, réussites et taux.
class HistorySummaryCard extends StatelessWidget {
  const HistorySummaryCard({
    super.key,
    required this.gamesPlayed,
    required this.successes,
    required this.successRate,
  });

  final int gamesPlayed;
  final int successes;
  final double successRate;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color onCard = scheme.onPrimaryContainer;

    return AppCard(
          color: scheme.primaryContainer,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Stack(
            children: <Widget>[
              const Positioned(
                right: -18,
                bottom: -32,
                child: BotanicalArt(
                  motif: BotanicalMotif.berries,
                  size: 128,
                  opacity: 0.4,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                          Icons.insights_rounded,
                          size: 22,
                          color: scheme.onPrimary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Ta progression',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: onCard,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              'Toutes les parties confondues',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: onCard.withValues(alpha: 0.75),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Expanded(
                          child: _Metric(
                            icon: Icons.sports_esports_outlined,
                            value: Formatters.number(gamesPlayed),
                            label: 'Parties',
                            color: onCard,
                          ),
                        ),
                        _Divider(color: onCard.withValues(alpha: 0.18)),
                        Expanded(
                          child: _Metric(
                            icon: Icons.task_alt_rounded,
                            value: Formatters.number(successes),
                            label: 'Réussites',
                            color: onCard,
                          ),
                        ),
                        _Divider(color: onCard.withValues(alpha: 0.18)),
                        Expanded(
                          child: _Metric(
                            icon: Icons.percent_rounded,
                            value: '${(successRate * 100).round()} %',
                            label: 'Réussite',
                            color: onCard,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        )
        .animate()
        .fadeIn(duration: const Duration(milliseconds: 420))
        .slideY(begin: 0.06, curve: Curves.easeOutCubic);
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 18, color: color.withValues(alpha: 0.8)),
        const SizedBox(height: AppSpacing.xs),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: theme.textTheme.headlineMedium?.copyWith(color: color),
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium?.copyWith(
            color: color.withValues(alpha: 0.78),
          ),
        ),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      color: color,
    );
  }
}
