import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';

/// Cadran circulaire affichant le temps restant de la manche.
///
/// Le chrono est fourni par le backend : ce widget ne fait qu'afficher la
/// valeur reçue via [SessionProvider.remaining]. Aucun décompte local n'est
/// utilisé pour valider une photo.
class TimerRing extends StatelessWidget {
  const TimerRing({
    super.key,
    required this.remaining,
    required this.total,
    this.size = 92,
  });

  final Duration remaining;
  final Duration total;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    final double totalMs = total.inMilliseconds.toDouble();
    final double progress = totalMs <= 0
        ? 0
        : (remaining.inMilliseconds / totalMs).clamp(0.0, 1.0);

    final Color color = progress > 0.5
        ? scheme.primary
        : progress > 0.2
        ? AppColors.warning
        : AppColors.error;

    return Semantics(
      label: 'Temps restant',
      value: Formatters.duration(remaining),
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: progress, end: progress),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        builder: (BuildContext context, double value, Widget? child) {
          return SizedBox.square(
            dimension: size,
            child: CustomPaint(
              painter: _TimerRingPainter(
                progress: value,
                color: color,
                trackColor: scheme.surfaceContainerHighest,
              ),
              child: child,
            ),
          );
        },
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    Formatters.duration(remaining),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'restant',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimerRingPainter extends CustomPainter {
  const _TimerRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const double stroke = 8;
    final Offset center = size.center(Offset.zero);
    final double radius = (size.shortestSide - stroke) / 2;

    final Paint trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final Paint arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    final double sweep = 2 * math.pi * progress;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      arcPaint,
    );

    // Point lumineux sur l'extrémité de l'arc.
    final double angle = -math.pi / 2 + sweep;
    final Offset tip =
        center + Offset(math.cos(angle), math.sin(angle)) * radius;
    canvas.drawCircle(tip, stroke * 0.28, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TimerRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor;
  }
}
