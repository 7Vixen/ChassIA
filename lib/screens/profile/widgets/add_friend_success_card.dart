import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_card.dart';

/// Confirmation animée après l'ajout d'un ami.
class AddFriendSuccessCard extends StatelessWidget {
  const AddFriendSuccessCard({
    super.key,
    required this.code,
    required this.onAddAnother,
    required this.onFinish,
  });

  final String code;
  final VoidCallback onAddAnother;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return AppCard(
      color: scheme.primaryContainer,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: <Widget>[
          Icon(Icons.check_circle_rounded, size: 48, color: scheme.primary),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Ami ajouté !',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              color: scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Le code $code rejoint maintenant ta liste d’amis.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Ajouter un autre ami',
            icon: Icons.person_add_alt_1_rounded,
            onPressed: onAddAnother,
            variant: AppButtonVariant.secondary,
          ),
          const SizedBox(height: AppSpacing.xs),
          AppButton(
            label: 'Terminé',
            onPressed: onFinish,
            variant: AppButtonVariant.ghost,
          ),
        ],
      ),
    ).animate().scale(
      begin: const Offset(0.94, 0.94),
      curve: Curves.easeOutBack,
      duration: const Duration(milliseconds: 320),
    );
  }
}
