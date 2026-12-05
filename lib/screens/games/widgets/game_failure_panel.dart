import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../models/prediction.dart';
import '../../../models/validation_result.dart';
import '../../../widgets/app_button.dart';
import 'game_prediction_row.dart';

/// Panneau d'échec : raison, prédictions du modèle et bouton « Réessayer ».
class GameFailurePanel extends StatelessWidget {
  const GameFailurePanel({
    super.key,
    required this.validation,
    required this.message,
    required this.canRetry,
    required this.onRetry,
    required this.onClose,
  });

  final ValidationResult? validation;
  final String? message;
  final bool canRetry;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  String get _reason {
    if (message != null && message!.trim().isNotEmpty) {
      return message!;
    }
    return switch (validation?.reason ?? '') {
      'no_match' => 'L’objet photographié ne correspond pas à la cible.',
      'low_confidence' =>
        'L’IA n’est pas assez sûre. Rapproche-toi et cadre mieux l’objet.',
      'time_expired' => 'Le temps est écoulé.',
      'session_used' => 'Cette manche a déjà été validée.',
      _ =>
        'Ce n’est pas encore la bonne cible. Réessaie dans le temps restant.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final List<Prediction> predictions =
        validation?.predictions.take(3).toList(growable: false) ??
        const <Prediction>[];

    return Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: scheme.error.withValues(alpha: 0.35)),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.error_outline_rounded, color: scheme.error),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Pas encore !',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Fermer le panneau',
                      onPressed: onClose,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _reason,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (predictions.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'L’IA a reconnu :',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ...predictions.map(
                    (Prediction prediction) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: GamePredictionRow(prediction: prediction),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: canRetry ? 'Réessayer' : 'Temps écoulé',
                  icon: canRetry
                      ? Icons.refresh_rounded
                      : Icons.timer_off_outlined,
                  onPressed: canRetry ? onRetry : null,
                ),
                if (!canRetry) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'La manche se termine : le résultat va s’afficher.',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 220.ms)
        .slideY(
          begin: 0.08,
          end: 0,
          duration: 260.ms,
          curve: Curves.easeOutCubic,
        );
  }
}
