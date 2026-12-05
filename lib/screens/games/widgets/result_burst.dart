import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Illustration animée du résultat : confettis en cas de succès, secousse
/// discrète en cas d'échec.
class ResultBurst extends StatefulWidget {
  const ResultBurst({super.key, required this.success});

  final bool success;

  @override
  State<ResultBurst> createState() => _ResultBurstState();
}

class _ResultBurstState extends State<ResultBurst>
    with SingleTickerProviderStateMixin {
  late final ConfettiController _confetti;
  late final AnimationController _shake;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 3));
    _shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );

    if (widget.success) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _confetti.play();
      });
    } else {
      _shake.forward();
    }
  }

  @override
  void dispose() {
    _confetti.dispose();
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color background = widget.success ? scheme.primary : scheme.error;
    final Color foreground = widget.success ? scheme.onPrimary : scheme.onError;

    final Widget badge = Container(
      width: 104,
      height: 104,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: background.withValues(alpha: 0.35),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Icon(
        widget.success ? Icons.check_rounded : Icons.close_rounded,
        size: 56,
        color: foreground,
      ),
    );

    return Semantics(
          label: widget.success ? 'Manche réussie' : 'Manche échouée',
          child: SizedBox(
            height: 168,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: <Widget>[
                Positioned.fill(
                  child: IgnorePointer(
                    child: ConfettiWidget(
                      confettiController: _confetti,
                      blastDirectionality: BlastDirectionality.explosive,
                      numberOfParticles: 22,
                      emissionFrequency: 0.05,
                      gravity: 0.22,
                      maxBlastForce: 24,
                      minBlastForce: 10,
                      minimumSize: const Size(8, 5),
                      maximumSize: const Size(14, 8),
                      shouldLoop: false,
                      colors: <Color>[
                        scheme.primary,
                        scheme.secondary,
                        AppColors.success,
                        AppColors.warning,
                        scheme.tertiary,
                      ],
                      strokeColor: scheme.onSurface,
                      strokeWidth: 0,
                    ),
                  ),
                ),
                ...List<Widget>.generate(2, (int index) {
                  final double size = 132.0 + index * AppSpacing.lg;
                  return IgnorePointer(
                    child: Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: background.withValues(
                            alpha: 0.16 - index * 0.06,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                AnimatedBuilder(
                  animation: _shake,
                  builder: (BuildContext context, Widget? child) {
                    final double t = _shake.value;
                    final double dx = math.sin(t * math.pi * 6) * 14 * (1 - t);
                    return Transform.translate(
                      offset: Offset(dx, 0),
                      child: child,
                    );
                  },
                  child: badge,
                ),
              ],
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 250.ms)
        .scale(
          begin: const Offset(0.7, 0.7),
          end: const Offset(1, 1),
          duration: 550.ms,
          curve: Curves.elasticOut,
        );
  }
}
