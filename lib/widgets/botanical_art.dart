import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Motifs botaniques dessinés à la main (style carnet / crayon de couleur).
enum BotanicalMotif { sprig, bloom, berries, branch }

/// Illustration botanique vectorielle légère (aucun asset lourd).
class BotanicalArt extends StatelessWidget {
  const BotanicalArt({
    super.key,
    required this.motif,
    this.size = 96,
    this.leafColor,
    this.flowerColor,
    this.opacity = 1,
  });

  final BotanicalMotif motif;
  final double size;
  final Color? leafColor;
  final Color? flowerColor;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color leafLine =
        leafColor ?? (isDark ? AppColors.sage : AppColors.forest);
    final Color flower =
        flowerColor ?? (isDark ? AppColors.pink : AppColors.deepPink);

    return Opacity(
      opacity: opacity,
      child: CustomPaint(
        size: Size.square(size),
        painter: _BotanicalPainter(
          motif: motif,
          leafLine: leafLine,
          leafTint: leafLine.withValues(alpha: isDark ? 0.28 : 0.22),
          flower: flower,
          flowerTint: flower.withValues(alpha: isDark ? 0.32 : 0.24),
          center: AppColors.warning,
        ),
      ),
    );
  }
}

class _BotanicalPainter extends CustomPainter {
  _BotanicalPainter({
    required this.motif,
    required this.leafLine,
    required this.leafTint,
    required this.flower,
    required this.flowerTint,
    required this.center,
  });

  final BotanicalMotif motif;
  final Color leafLine;
  final Color leafTint;
  final Color flower;
  final Color flowerTint;
  final Color center;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.shortestSide / 100.0;
    canvas.save();
    canvas.scale(s);

    final Paint stem = Paint()
      ..color = leafLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (motif) {
      case BotanicalMotif.sprig:
        _paintSprig(canvas, stem);
      case BotanicalMotif.branch:
        _paintBranch(canvas, stem);
      case BotanicalMotif.bloom:
        _paintBloom(canvas, stem);
      case BotanicalMotif.berries:
        _paintBerries(canvas, stem);
    }
    canvas.restore();
  }

  void _paintSprig(Canvas canvas, Paint stem) {
    final Path path = Path()
      ..moveTo(50, 97)
      ..cubicTo(48, 74, 53, 50, 50, 14);
    canvas.drawPath(path, stem);

    final List<(double t, double side, double len)> leaves =
        <(double, double, double)>[
          (0.18, 1, 30),
          (0.28, -1, 27),
          (0.42, 1, 29),
          (0.54, -1, 25),
          (0.68, 1, 23),
          (0.80, -1, 19),
        ];
    for (final (double t, double side, double len) in leaves) {
      final Offset p = _cubic(50, 97, 48, 74, 53, 50, 50, 14, t);
      _leaf(
        canvas,
        base: p,
        angleDeg: (side > 0 ? -52.0 : -128.0) + (t * 14 - 8) * side,
        length: len,
        width: len * 0.34,
      );
    }
    _leaf(
      canvas,
      base: const Offset(50, 27),
      angleDeg: -93,
      length: 19,
      width: 6.5,
    );
  }

  void _paintBranch(Canvas canvas, Paint stem) {
    final Path path = Path()
      ..moveTo(4, 90)
      ..cubicTo(28, 78, 48, 56, 92, 16);
    canvas.drawPath(path, stem);

    const List<(double t, double side, double len)> leaves =
        <(double, double, double)>[
          (0.2, 1, 26),
          (0.32, -1, 24),
          (0.46, 1, 25),
          (0.6, -1, 22),
          (0.74, 1, 20),
          (0.86, -1, 16),
        ];
    for (final (double t, double side, double len) in leaves) {
      final Offset p = _cubic(4, 90, 28, 78, 48, 56, 92, 16, t);
      final Offset tangent = _cubicTangent(4, 90, 28, 78, 48, 56, 92, 16, t);
      final double baseAngle =
          math.atan2(tangent.dy, tangent.dx) * 180 / math.pi;
      _leaf(
        canvas,
        base: p,
        angleDeg: baseAngle + side * 58,
        length: len,
        width: len * 0.36,
      );
    }
  }

  void _paintBloom(Canvas canvas, Paint stem) {
    final Path path = Path()
      ..moveTo(50, 97)
      ..cubicTo(46, 84, 54, 74, 50, 56);
    canvas.drawPath(path, stem);
    _leaf(
      canvas,
      base: const Offset(51, 84),
      angleDeg: -150,
      length: 24,
      width: 8.5,
    );
    _leaf(
      canvas,
      base: const Offset(51, 78),
      angleDeg: -30,
      length: 22,
      width: 8,
    );

    const Offset c = Offset(50, 38);
    // 5 pétales en forme de goutte autour du cœur
    for (int i = 0; i < 5; i++) {
      final double a = -math.pi / 2 + i * 2 * math.pi / 5;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(a);
      final Path petal = Path()
        ..moveTo(0, 0)
        ..cubicTo(5, -8, 14, -8, 19, -1.5)
        ..cubicTo(15, 5.5, 5, 6, 0, 0)
        ..close();
      canvas.drawPath(petal, Paint()..color = flowerTint);
      canvas.drawPath(
        petal,
        Paint()
          ..color = flower
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.restore();
    }
    canvas.drawCircle(c, 5.2, Paint()..color = center.withValues(alpha: 0.9));
    canvas.drawCircle(
      c,
      5.2,
      Paint()
        ..color = leafLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(c, 1.3, Paint()..color = leafLine);
  }

  void _paintBerries(Canvas canvas, Paint stem) {
    final Path path = Path()
      ..moveTo(12, 86)
      ..cubicTo(30, 70, 42, 48, 66, 22);
    canvas.drawPath(path, stem);

    _leaf(
      canvas,
      base: const Offset(36, 60),
      angleDeg: 20,
      length: 26,
      width: 9,
    );
    _leaf(
      canvas,
      base: const Offset(48, 44),
      angleDeg: 150,
      length: 22,
      width: 8,
    );

    const List<(Offset, double)> berries = <(Offset, double)>[
      (Offset(64, 34), 9),
      (Offset(76, 44), 8),
      (Offset(56, 50), 7.5),
      (Offset(70, 58), 6.5),
    ];
    for (final (Offset p, double r) in berries) {
      canvas.drawCircle(p, r, Paint()..color = flowerTint);
      canvas.drawCircle(
        p,
        r,
        Paint()
          ..color = flower
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      canvas.drawCircle(
        p.translate(-r * 0.32, -r * 0.32),
        r * 0.22,
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
    }
  }

  void _leaf(
    Canvas canvas, {
    required Offset base,
    required double angleDeg,
    required double length,
    required double width,
  }) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(angleDeg * math.pi / 180);

    final Path leaf = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(length * 0.45, -width * 1.35, length, 0)
      ..quadraticBezierTo(length * 0.45, width * 1.25, 0, 0)
      ..close();

    canvas.drawPath(leaf, Paint()..color = leafTint);
    final Paint line = Paint()
      ..color = leafLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(leaf, line);
    // Nervure centrale discrète
    canvas.drawLine(
      Offset(length * 0.08, 0),
      Offset(length * 0.88, 0),
      line..strokeWidth = 1.0,
    );
    // Petites nervures latérales (effet croquis)
    final Paint hatch = Paint()
      ..color = leafLine.withValues(alpha: 0.55)
      ..strokeWidth = 0.8
      ..strokeCap = StrokeCap.round;
    for (final double t in <double>[0.35, 0.55, 0.72]) {
      final double h = width * 0.55 * math.sin(math.pi * t);
      canvas.drawLine(
        Offset(length * t, 0),
        Offset(length * (t + 0.1), -h),
        hatch,
      );
      canvas.drawLine(
        Offset(length * t, 0),
        Offset(length * (t + 0.1), h * 0.9),
        hatch,
      );
    }
    canvas.restore();
  }

  Offset _cubic(
    double x0,
    double y0,
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
    double t,
  ) {
    final double u = 1 - t;
    final double x =
        u * u * u * x0 +
        3 * u * u * t * x1 +
        3 * u * t * t * x2 +
        t * t * t * x3;
    final double y =
        u * u * u * y0 +
        3 * u * u * t * y1 +
        3 * u * t * t * y2 +
        t * t * t * y3;
    return Offset(x, y);
  }

  Offset _cubicTangent(
    double x0,
    double y0,
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
    double t,
  ) {
    final double u = 1 - t;
    final double dx =
        3 * u * u * (x1 - x0) + 6 * u * t * (x2 - x1) + 3 * t * t * (x3 - x2);
    final double dy =
        3 * u * u * (y1 - y0) + 6 * u * t * (y2 - y1) + 3 * t * t * (y3 - y2);
    return Offset(dx, dy);
  }

  @override
  bool shouldRepaint(covariant _BotanicalPainter old) {
    return old.motif != motif ||
        old.leafLine != leafLine ||
        old.flower != flower;
  }
}
