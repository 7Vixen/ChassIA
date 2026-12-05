import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../models/game_target.dart';
import 'game_round_info.dart';
import 'target_card.dart';
import 'timer_ring.dart';

/// Panneau du haut : chrono, rappel de manche et carte de la cible.
class GameTargetPanel extends StatelessWidget {
  const GameTargetPanel({
    super.key,
    required this.remaining,
    required this.total,
    required this.attempts,
    required this.target,
    required this.skipsRemaining,
    required this.skipPenalty,
    required this.compact,
    required this.skipping,
    this.onSkip,
  });

  final Duration remaining;
  final Duration total;
  final int attempts;
  final GameTarget target;
  final int skipsRemaining;
  final int skipPenalty;
  final bool compact;
  final bool skipping;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              TimerRing(
                remaining: remaining,
                total: total,
                size: compact ? 78 : 94,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: GameRoundInfo(attempts: attempts, compact: compact),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          TargetCard(
            target: target,
            skipsRemaining: skipsRemaining,
            skipPenalty: skipPenalty,
            onSkip: onSkip,
            skipping: skipping,
            compact: compact,
          ),
        ],
      ),
    );
  }
}
