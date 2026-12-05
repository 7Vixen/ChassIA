import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/theme/app_spacing.dart';

/// Squelette de chargement de l'historique (en-tête, graphique, parties).
class HistorySkeleton extends StatelessWidget {
  const HistorySkeleton({super.key});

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
        children: const <Widget>[
          _SkeletonBox(height: 154),
          SizedBox(height: AppSpacing.md),
          _SkeletonBox(height: 244),
          SizedBox(height: AppSpacing.lg),
          _SkeletonBox(height: 22, width: 180),
          SizedBox(height: AppSpacing.md),
          _SkeletonBox(height: 96),
          SizedBox(height: AppSpacing.sm),
          _SkeletonBox(height: 96),
          SizedBox(height: AppSpacing.sm),
          _SkeletonBox(height: 96),
          SizedBox(height: AppSpacing.sm),
          _SkeletonBox(height: 96),
        ],
      ),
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
