import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/botanical_art.dart';

/// Écran de démarrage façon couverture de carnet botanique.
/// RootGate gère la navigation.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          // Halo rose poudré très doux derrière le sceau
          Center(
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    scheme.primaryContainer.withValues(alpha: 0.55),
                    scheme.primaryContainer.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          const Positioned(
            top: -18,
            right: -34,
            child: BotanicalArt(
              motif: BotanicalMotif.branch,
              size: 180,
              opacity: 0.7,
            ),
          ),
          const Positioned(
            bottom: -22,
            left: -34,
            child: BotanicalArt(
              motif: BotanicalMotif.sprig,
              size: 180,
              opacity: 0.65,
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: AppSpacing.screenPadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const AppLogo(size: 132)
                        .animate()
                        .fadeIn(duration: 600.ms)
                        .scale(
                          begin: const Offset(0.82, 0.82),
                          end: const Offset(1, 1),
                          curve: Curves.easeOutBack,
                        ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                          'ChassIA',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.displayMedium?.copyWith(
                            fontSize: 46,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.6,
                            color: scheme.onSurface,
                          ),
                        )
                        .animate()
                        .fadeIn(delay: 220.ms, duration: 500.ms)
                        .slideY(
                          begin: 0.25,
                          end: 0,
                          curve: Curves.easeOutCubic,
                        ),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      width: 34,
                      height: 3,
                      decoration: BoxDecoration(
                        color: scheme.tertiary,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm + 2),
                    Text(
                      'Photographie. Découvre. Gagne.',
                      textAlign: TextAlign.center,
                      style: AppTypography.monoLabel(
                        theme.textTheme,
                        color: scheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ).animate().fadeIn(delay: 380.ms, duration: 500.ms),
                    const SizedBox(height: AppSpacing.xxl),
                    const _PulsingDots().animate().fadeIn(
                      delay: 620.ms,
                      duration: 400.ms,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Préparation de votre chasse…',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ).animate().fadeIn(delay: 680.ms, duration: 400.ms),
                  ],
                ),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 22,
            child: Center(child: _JournalMark()),
          ),
        ],
      ),
    );
  }
}

/// Mention éditoriale discrète en pied de couverture.
class _JournalMark extends StatelessWidget {
  const _JournalMark();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Text(
      'CARNET DE DÉCOUVERTE',
      style: AppTypography.monoLabel(
        theme.textTheme,
        color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
        fontSize: 9,
      ),
    );
  }
}

/// Trois points pulsés, plus discrets qu'un spinner plein écran.
class _PulsingDots extends StatefulWidget {
  const _PulsingDots();

  @override
  State<_PulsingDots> createState() => _PulsingDotsState();
}

class _PulsingDotsState extends State<_PulsingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Semantics(
      label: 'Chargement',
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: List<Widget>.generate(3, (int index) {
              final double phase = (_controller.value + index / 3) % 1;
              final double opacity = 0.25 + 0.75 * (1 - (2 * phase - 1).abs());
              return Container(
                width: AppSpacing.sm,
                height: AppSpacing.sm,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                decoration: BoxDecoration(
                  color: (index == 1 ? AppColors.sage : scheme.tertiary)
                      .withValues(alpha: opacity),
                  shape: BoxShape.circle,
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
