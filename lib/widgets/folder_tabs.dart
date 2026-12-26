import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';

/// Onglet de dossier papier (étiquette + icône facultative).
class FolderTab {
  const FolderTab({required this.label, this.icon});

  final String label;
  final IconData? icon;
}

/// Barre d'onglets de dossier superposés, fidèle à l'esthétique scrapbook.
///
/// Les onglets sont fonctionnels : l'index sélectionné est mis en avant
/// (plus haut, couleur pleine, texte encre) et remonte au-dessus des autres.
class FolderTabBar extends StatelessWidget {
  const FolderTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
    this.padding,
  });

  final List<FolderTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final EdgeInsetsGeometry? padding;

  static const List<Color> _lightTints = <Color>[
    AppColors.blush,
    AppColors.lightSage,
    AppColors.paperSecondary,
    AppColors.palePink,
    AppColors.paperDeep,
  ];

  static const List<Color> _lightActive = <Color>[
    AppColors.pink,
    AppColors.sage,
    AppColors.paperDeep,
    AppColors.pink,
    AppColors.sage,
  ];

  static const List<Color> _darkTints = <Color>[
    Color(0xFF45303A),
    Color(0xFF324132),
    Color(0xFF352B25),
    Color(0xFF43303A),
    Color(0xFF3C3229),
  ];

  static const List<Color> _darkActive = <Color>[
    AppColors.pink,
    AppColors.sage,
    Color(0xFF8A7663),
    AppColors.pink,
    AppColors.sage,
  ];

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final List<Color> tints = isDark ? _darkTints : _lightTints;
    final List<Color> actives = isDark ? _darkActive : _lightActive;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      clipBehavior: Clip.none,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          for (int i = 0; i < tabs.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: _FolderTabButton(
                tab: tabs[i],
                selected: i == selectedIndex,
                background: tints[i % tints.length],
                activeColor: actives[i % actives.length],
                onTap: () => onSelected(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _FolderTabButton extends StatelessWidget {
  const _FolderTabButton({
    required this.tab,
    required this.selected,
    required this.background,
    required this.activeColor,
    required this.onTap,
  });

  final FolderTab tab;
  final bool selected;
  final Color background;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color foreground = selected
        ? (isDark && activeColor == AppColors.pink
              ? AppColors.ink
              : AppColors.deepForest)
        : theme.colorScheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          height: selected ? 48 : 40,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: selected ? activeColor : background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            border: Border.all(
              color: (isDark ? AppColors.nightOutline : AppColors.paperBorder)
                  .withValues(alpha: selected ? 1 : 0.7),
            ),
            boxShadow: selected ? AppShadows.card(context) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (tab.icon != null) ...<Widget>[
                Icon(
                  tab.icon,
                  size: 16,
                  color: selected
                      ? (isDark ? AppColors.ink : AppColors.darkBrown)
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              Text(
                tab.label,
                style:
                    AppTypography.monoLabel(
                      theme.textTheme,
                      color: selected ? AppColors.ink : foreground,
                      fontSize: 11,
                    ).copyWith(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
