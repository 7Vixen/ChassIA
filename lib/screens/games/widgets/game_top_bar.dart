import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../providers/session_provider.dart';

/// Barre supérieure de la partie : fermeture, jeu, catégorie et tentative.
class GameTopBar extends StatelessWidget implements PreferredSizeWidget {
  const GameTopBar({
    super.key,
    required this.gameName,
    required this.categoryName,
    required this.onQuit,
  });

  static const double toolbarHeight = 68;

  final String gameName;
  final String categoryName;
  final VoidCallback onQuit;

  @override
  Size get preferredSize => const Size.fromHeight(toolbarHeight);

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return AppBar(
      toolbarHeight: toolbarHeight,
      leading: IconButton(
        tooltip: 'Quitter la partie',
        onPressed: onQuit,
        icon: const Icon(Icons.close_rounded),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            gameName,
            style: theme.textTheme.titleMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            categoryName,
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
      actions: <Widget>[
        Center(
          child: Consumer<SessionProvider>(
            builder:
                (BuildContext context, SessionProvider session, Widget? child) {
                  final int attempt = session.attempts + 1;
                  return Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.md),
                    child: Semantics(
                      label: 'Tentative $attempt',
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          borderRadius: AppRadius.pillAll,
                        ),
                        child: Text(
                          'Tentative $attempt',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  );
                },
          ),
        ),
      ],
    );
  }
}
