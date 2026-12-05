import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../widgets/app_button.dart';

/// Barre d'actions du résultat : rejouer, autres jeux ou terminer.
class ResultActions extends StatelessWidget {
  const ResultActions({
    super.key,
    required this.replaying,
    required this.onReplay,
    required this.onOtherGames,
    required this.onFinish,
  });

  final bool replaying;
  final VoidCallback onReplay;
  final VoidCallback onOtherGames;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AppButton(
            label: 'Rejouer',
            icon: Icons.replay_rounded,
            loading: replaying,
            onPressed: onReplay,
          ),
          const SizedBox(height: AppSpacing.sm),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final Widget otherGames = AppButton(
                label: 'Autres jeux',
                icon: Icons.grid_view_rounded,
                variant: AppButtonVariant.secondary,
                onPressed: onOtherGames,
              );
              final Widget finish = AppButton(
                label: 'Terminer',
                icon: Icons.check_rounded,
                variant: AppButtonVariant.ghost,
                onPressed: onFinish,
              );

              if (constraints.maxWidth < 380) {
                return Column(
                  children: <Widget>[
                    otherGames,
                    const SizedBox(height: AppSpacing.sm),
                    finish,
                  ],
                );
              }

              return Row(
                children: <Widget>[
                  Expanded(child: otherGames),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: finish),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
