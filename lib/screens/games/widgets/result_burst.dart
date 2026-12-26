import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../widgets/botanical_art.dart';
import '../../../widgets/stamp_badge.dart';

/// Tampon animé du résultat : confettis et sceau vert sauge en cas de succès,
/// secousse discrète et sceau rose-rouge en cas d'échec.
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
    final Color accent = widget.success ? AppColors.success : AppColors.error;

    final Widget stamp = StampBadge(
      size: 128,
      color: accent,
      rotation: -0.12,
      child: Icon(
        widget.success ? Icons.check_rounded : Icons.close_rounded,
        size: 54,
        color: accent,
      ),
    );

    return Semantics(
          label: widget.success ? 'Manche réussie' : 'Manche échouée',
          child: SizedBox(
            height: 176,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: <Widget>[
                Positioned(
                  left: -18,
                  bottom: -8,
                  child: BotanicalArt(
                    motif: widget.success
                        ? BotanicalMotif.bloom
                        : BotanicalMotif.berries,
                    size: 108,
                    opacity: 0.55,
                  ),
                ),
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
                        AppColors.pink,
                        AppColors.sage,
                        AppColors.warning,
                        AppColors.deepPink,
                        AppColors.forest,
                      ],
                      strokeColor: AppColors.darkBrown,
                      strokeWidth: 0,
                    ),
                  ),
                ),
                ...List<Widget>.generate(2, (int index) {
                  final double size = 142.0 + index * AppSpacing.lg;
                  return IgnorePointer(
                    child: Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: accent.withValues(alpha: 0.22 - index * 0.09),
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
                  child: stamp,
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
