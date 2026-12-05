import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/loading_skeleton.dart';

/// Squelette des deux tuiles de statistiques de l'accueil.
class HomeStatsSkeleton extends StatelessWidget {
  const HomeStatsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: AppCard(
            child: SizedBox(
              height: 84,
              child: LoadingSkeleton(lines: 2, lineHeight: 14),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: AppCard(
            child: SizedBox(
              height: 84,
              child: LoadingSkeleton(lines: 2, lineHeight: 14),
            ),
          ),
        ),
      ],
    );
  }
}
