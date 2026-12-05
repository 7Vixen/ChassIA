import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/loading_skeleton.dart';

/// Squelette de chargement du catalogue sur l'accueil.
class HomeGamesSkeleton extends StatelessWidget {
  const HomeGamesSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Column(
      children: List<Widget>.generate(2, (int index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: AppCard(
            child: Row(
              children: <Widget>[
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: AppRadius.mdAll,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                const Expanded(
                  child: LoadingSkeleton(lines: 2, lineHeight: 12),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
