import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/theme/app_spacing.dart';

/// Squelette de chargement du classement (podium et liste).
class LeaderboardSkeleton extends StatelessWidget {
  const LeaderboardSkeleton({super.key, this.showPodium = true});

  final bool showPodium;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Shimmer.fromColors(
      baseColor: scheme.surfaceContainerHighest,
      highlightColor: scheme.surface,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.sm,
          AppSpacing.screenHorizontal,
          AppSpacing.lg,
        ),
        children: <Widget>[
          if (showPodium) ...<Widget>[
            const SizedBox(
              height: 224,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(child: _PodiumBlock(height: 136)),
                  SizedBox(width: AppSpacing.sm),
                  Expanded(child: _PodiumBlock(height: 176)),
                  SizedBox(width: AppSpacing.sm),
                  Expanded(child: _PodiumBlock(height: 112)),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          const _SkeletonBox(height: 22, width: 190),
          const SizedBox(height: AppSpacing.md),
          for (int index = 0; index < 7; index++) ...<Widget>[
            const _SkeletonBox(height: 64),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

class _PodiumBlock extends StatelessWidget {
  const _PodiumBlock({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final Color color = Theme.of(context).colorScheme.surfaceContainerHighest;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          height: 16,
          width: 64,
          decoration: BoxDecoration(
            color: color,
            borderRadius: AppRadius.smAll,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Container(
          height: 12,
          width: 44,
          decoration: BoxDecoration(
            color: color,
            borderRadius: AppRadius.smAll,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.lg),
            ),
          ),
        ),
      ],
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({required this.height, this.width});

  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width ?? double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: AppRadius.lgAll,
      ),
    );
  }
}
