import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../models/game_category.dart';
import '../../../widgets/category_card.dart';

/// Grille des catégories (hors « Mix / Aléatoire »).
class CategoryGridSliver extends StatelessWidget {
  const CategoryGridSliver({
    super.key,
    required this.categories,
    required this.onTap,
  });

  final List<GameCategory> categories;
  final ValueChanged<GameCategory> onTap;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: AppSpacing.sm,
          crossAxisSpacing: AppSpacing.sm,
          mainAxisExtent: 164,
        ),
        delegate: SliverChildBuilderDelegate((BuildContext context, int index) {
          final GameCategory category = categories[index];
          return CategoryCard(category: category, onTap: () => onTap(category));
        }, childCount: categories.length),
      ),
    );
  }
}
