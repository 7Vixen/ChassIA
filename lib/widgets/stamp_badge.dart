import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';

/// Tampon encreur circulaire (succès, échec, badge, note de carnet).
class StampBadge extends StatelessWidget {
  const StampBadge({
    super.key,
    required this.child,
    this.size = 112,
    this.color,
    this.rotation = -0.1,
    this.wash = true,
  });

  final Widget child;
  final double size;
  final Color? color;
  final double rotation;
  final bool wash;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color inkColor = color ?? theme.colorScheme.tertiary;

    return Transform.rotate(
      angle: rotation,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _StampPainter(
            color: inkColor,
            wash: wash ? inkColor.withValues(alpha: 0.12) : null,
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

/// Étiquette / tampon texte (ex. « RÉUSSI », « +12 POINTS »).
class InkLabel extends StatelessWidget {
  const InkLabel({super.key, required this.label, this.color, this.icon});

  final String label;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color ink = color ?? theme.colorScheme.tertiary;

    return Transform.rotate(
      angle: -0.04,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: ink.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: ink, width: 1.4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 14, color: ink),
              const SizedBox(width: 6),
            ],
            Text(
              label.toUpperCase(),
              style: AppTypography.monoLabel(
                theme.textTheme,
                color: ink,
                fontSize: 11,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _StampPainter extends CustomPainter {
  _StampPainter({required this.color, this.wash});

  final Color color;
  final Color? wash;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = size.center(Offset.zero);
    final double r = size.shortestSide / 2;

    if (wash != null) {
      canvas.drawCircle(c, r * 0.94, Paint()..color = wash!);
    }

    final Paint ring = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.6, r * 0.045)
      ..strokeCap = StrokeCap.round;

    // Double anneau extérieur
    canvas.drawCircle(c, r * 0.92, ring);
    canvas.drawCircle(
      c,
      r * 0.84,
      Paint()
        ..color = color.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, r * 0.02),
    );

    // Couronne de petits traits (effet tampon encreur)
    final int dashes = 28;
    final Paint dash = Paint()
      ..color = color.withValues(alpha: 0.65)
      ..strokeWidth = math.max(1, r * 0.025)
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < dashes; i++) {
      final double a = i * 2 * math.pi / dashes;
      final Offset dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + dir * (r * 0.76), c + dir * (r * 0.80), dash);
    }
  }

  @override
  bool shouldRepaint(covariant _StampPainter old) {
    return old.color != color || old.wash != wash;
  }
}

/// Petite étincelle décorative rose (écho du logo).
class SparkleDot extends StatelessWidget {
  const SparkleDot({super.key, this.size = 14, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.auto_awesome,
      size: size,
      color: color ?? AppColors.deepPink,
    );
  }
}
