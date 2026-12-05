import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/daily_score.dart';
import '../../../widgets/app_card.dart';

/// Graphique des points gagnés sur les sept derniers jours.
class WeeklyActivityChart extends StatelessWidget {
  const WeeklyActivityChart({super.key, required this.scores});

  final List<DailyScore> scores;

  static const List<String> _dayLabels = <String>[
    'Lun',
    'Mar',
    'Mer',
    'Jeu',
    'Ven',
    'Sam',
    'Dim',
  ];

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final int weekTotal = scores.fold<int>(
      0,
      (int sum, DailyScore day) => sum + day.score,
    );
    final int bestDay = scores.fold<int>(
      0,
      (int best, DailyScore day) => math.max(best, day.score),
    );

    return AppCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: Icon(
                      Icons.show_chart_rounded,
                      size: 22,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '7 derniers jours',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Points gagnés par jour',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: Text(
                      Formatters.points(weekTotal),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              if (weekTotal == 0 && bestDay == 0)
                _EmptyWeek(theme: theme)
              else
                SizedBox(
                  height: 176,
                  child: LineChart(
                    _chartData(theme, scheme, bestDay),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                  ),
                ),
            ],
          ),
        )
        .animate()
        .fadeIn(duration: const Duration(milliseconds: 460))
        .slideY(begin: 0.05, curve: Curves.easeOutCubic);
  }

  LineChartData _chartData(ThemeData theme, ColorScheme scheme, int bestDay) {
    final double interval = math.max(1, (bestDay * 1.2 / 4).ceilToDouble());
    final double maxY = math.max(
      interval,
      ((bestDay * 1.2) / interval).ceilToDouble() * interval,
    );
    final TextStyle? labelStyle = theme.textTheme.labelMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return LineChartData(
      minX: 0,
      maxX: (scores.length - 1).toDouble(),
      minY: 0,
      maxY: maxY,
      clipData: const FlClipData.all(),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: interval,
        getDrawingHorizontalLine: (double value) => FlLine(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
          strokeWidth: 1,
          dashArray: <int>[4, 4],
        ),
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        show: true,
        topTitles: const AxisTitles(),
        rightTitles: const AxisTitles(),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 40,
            interval: interval,
            getTitlesWidget: (double value, TitleMeta meta) {
              return SideTitleWidget(
                meta: meta,
                space: AppSpacing.sm,
                child: Text(
                  Formatters.number(value.round()),
                  style: labelStyle,
                ),
              );
            },
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 32,
            interval: 1,
            getTitlesWidget: (double value, TitleMeta meta) {
              final int index = value.round();
              if (index < 0 || index >= scores.length) {
                return const SizedBox.shrink();
              }
              return SideTitleWidget(
                meta: meta,
                space: AppSpacing.sm,
                child: Text(
                  _dayLabels[scores[index].date.weekday - 1],
                  style: labelStyle,
                ),
              );
            },
          ),
        ),
      ),
      lineTouchData: LineTouchData(
        enabled: true,
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (LineBarSpot spot) => scheme.inverseSurface,
          tooltipBorderRadius: AppRadius.mdAll,
          tooltipPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          getTooltipItems: (List<LineBarSpot> spots) {
            return spots
                .map((LineBarSpot spot) {
                  final int index = spot.x.round().clamp(0, scores.length - 1);
                  final DailyScore day = scores[index];
                  return LineTooltipItem(
                    '${Formatters.points(day.score)}\n${Formatters.shortDate(day.date)}',
                    theme.textTheme.labelMedium!.copyWith(
                      color: scheme.onInverseSurface,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  );
                })
                .toList(growable: false);
          },
        ),
      ),
      lineBarsData: <LineChartBarData>[
        LineChartBarData(
          spots: <FlSpot>[
            for (int index = 0; index < scores.length; index++)
              FlSpot(index.toDouble(), scores[index].score.toDouble()),
          ],
          isCurved: true,
          curveSmoothness: 0.28,
          preventCurveOverShooting: true,
          barWidth: 3,
          isStrokeCapRound: true,
          isStrokeJoinRound: true,
          color: scheme.primary,
          dotData: FlDotData(
            show: true,
            getDotPainter:
                (FlSpot spot, double percent, LineChartBarData bar, int index) {
                  return FlDotCirclePainter(
                    radius: 3.5,
                    color: scheme.primary,
                    strokeWidth: 2,
                    strokeColor: scheme.surface,
                  );
                },
          ),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                scheme.primary.withValues(alpha: 0.26),
                scheme.primary.withValues(alpha: 0.02),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyWeek extends StatelessWidget {
  const _EmptyWeek({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = theme.colorScheme;

    return SizedBox(
      height: 148,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.calendar_today_rounded,
              size: 28,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Aucune activité cette semaine',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Vos prochaines parties apparaîtront ici.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
