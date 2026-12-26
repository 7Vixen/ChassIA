import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Fond papier global de l'application : couleur + grain discret répété.
///
/// Posé par le `builder` de `MaterialApp` derrière le `Navigator` ; les
/// `Scaffold` du thème sont transparents pour laisser voir ce papier.
class PaperBackdrop extends StatelessWidget {
  const PaperBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? AppColors.nightBackground : AppColors.paper,
        image: DecorationImage(
          image: AssetImage(
            isDark
                ? 'assets/textures/paper_grain_dark.png'
                : 'assets/textures/paper_grain.png',
          ),
          repeat: ImageRepeat.repeat,
        ),
      ),
      child: child,
    );
  }
}

/// Voile de grain discret à poser sur une surface papier (carte, panneau).
class PaperGrain extends StatelessWidget {
  const PaperGrain({super.key, this.opacity = 1});

  final double opacity;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return IgnorePointer(
      child: Opacity(
        opacity: opacity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(
                isDark
                    ? 'assets/textures/paper_grain_dark.png'
                    : 'assets/textures/paper_grain.png',
              ),
              repeat: ImageRepeat.repeat,
            ),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}
