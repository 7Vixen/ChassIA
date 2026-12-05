import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/theme/app_spacing.dart';

/// Squelette de chargement du profil.
class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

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
          _SkeletonBox(height: 196),
          SizedBox(height: AppSpacing.lg),
          _SkeletonBox(height: 22, width: 160),
          SizedBox(height: AppSpacing.sm),
          _SkeletonBox(height: 148),
          SizedBox(height: AppSpacing.lg),
          _SkeletonBox(height: 22, width: 170),
          SizedBox(height: AppSpacing.sm),
          _SkeletonBox(height: 112),
          SizedBox(height: AppSpacing.lg),
          _SkeletonBox(height: 22, width: 140),
          SizedBox(height: AppSpacing.sm),
          _SkeletonBox(height: 72),
          SizedBox(height: AppSpacing.sm),
          _SkeletonBox(height: 72),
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
