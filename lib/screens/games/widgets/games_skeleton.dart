import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/theme/app_spacing.dart';

/// Squelette de chargement de la liste des jeux.
class GamesSkeleton extends StatelessWidget {
  const GamesSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    Widget skeletonBar({
      double? width,
      required double height,
      double radius = AppRadius.sm,
    }) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
    }

    return Semantics(
      label: 'Chargement des jeux',
      child: ExcludeSemantics(
        child: Shimmer.fromColors(
          baseColor: scheme.surfaceContainerHighest,
          highlightColor: scheme.surface,
          child: ListView(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
            ),
            children: <Widget>[
              skeletonBar(width: 180, height: 28),
              const SizedBox(height: AppSpacing.sm),
              skeletonBar(width: 260, height: 16),
              const SizedBox(height: AppSpacing.lg),
              ...List<Widget>.generate(3, (int index) {
                return Container(
                  height: 172,
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: AppRadius.lgAll,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: AppRadius.mdAll,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            skeletonBar(width: 140, height: 20),
                            const SizedBox(height: AppSpacing.sm),
                            skeletonBar(height: 12),
                            const SizedBox(height: AppSpacing.xs),
                            skeletonBar(width: 200, height: 12),
                            const Spacer(),
                            skeletonBar(width: 220, height: 12),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
