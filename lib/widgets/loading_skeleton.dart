import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../core/theme/app_spacing.dart';

/// Squelette de chargement animé (shimmer) aux teintes papier.
class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({super.key, this.lines = 3, this.lineHeight = 16});

  final int lines;
  final double lineHeight;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Shimmer.fromColors(
      baseColor: scheme.outlineVariant.withValues(alpha: 0.55),
      highlightColor: scheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List<Widget>.generate(lines, (int index) {
          return Container(
            height: index == 0 ? lineHeight * 1.6 : lineHeight,
            width: index == 0 ? double.infinity : null,
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            decoration: BoxDecoration(
              color: scheme.outlineVariant.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
          );
        }),
      ),
    );
  }
}
