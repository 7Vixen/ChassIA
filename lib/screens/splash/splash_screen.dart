import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../widgets/app_logo.dart';

/// Écran de démarrage purement visuel : RootGate gère la navigation.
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
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[scheme.surface, theme.scaffoldBackgroundColor],
              ),
            ),
          ),
          Positioned(
            top: -130,
            right: -90,
            child: _SplashGlow(
              color: scheme.primary.withValues(alpha: 0.16),
              size: 300,
            ),
          ),
          Positioned(
            bottom: -150,
            left: -110,
            child: _SplashGlow(
              color: AppColors.accent.withValues(alpha: 0.10),
              size: 280,
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: AppSpacing.screenPadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: scheme.surface,
                            borderRadius: AppRadius.xlAll,
                            border: Border.all(color: scheme.outlineVariant),
                          ),
                          child: const AppLogo(),
                        )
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
                    Text(
                      'Photographie. Découvre. Gagne.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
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
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ).animate().fadeIn(delay: 680.ms, duration: 400.ms),
                  ],
                ),
              ),
            ),
          ),
        ],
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
                  color: scheme.primary.withValues(alpha: opacity),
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

/// Halo radial utilisé en arrière-plan.
class _SplashGlow extends StatelessWidget {
  const _SplashGlow({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: <Color>[color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
