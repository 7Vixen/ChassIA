import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../widgets/empty_state.dart';

/// Contenu affiché lorsqu'aucune session de jeu n'est active.
class GamePlayEmptyView extends StatelessWidget {
  const GamePlayEmptyView({
    super.key,
    required this.finishing,
    required this.onBack,
  });

  final bool finishing;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    if (finishing) {
      return Center(child: CircularProgressIndicator(color: scheme.primary));
    }

    return Padding(
      padding: AppSpacing.screenPadding,
      child: EmptyState(
        title: 'Aucune partie en cours',
        message:
            'Reviens au choix des catégories pour démarrer une '
            'nouvelle manche.',
        icon: Icons.center_focus_strong_outlined,
        actionLabel: 'Retour aux jeux',
        onAction: onBack,
      ),
    );
  }
}
