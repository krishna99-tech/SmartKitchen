import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../core/theme/colors.dart';
import '../models/kitchen_models.dart';
import '../core/utils/formatters.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Bar chart showing per-material consumption
class ConsumptionBarChart extends StatelessWidget {
  final List<KConsumptionSummary> data;

  const ConsumptionBarChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();
    final maxY = data.fold<double>(0, (m, d) => d.totalConsumedGrams > m ? d.totalConsumedGrams : m) * 1.2;

    return SizedBox(
      height: 220.h,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY == 0 ? 100 : maxY,
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => kFigmaCharcoal,
              getTooltipItem: (group, _, rod, __) => BarTooltipItem(
                '${data[group.x].material}\n${rod.toY.toStringAsFixed(0)}g',
                TextStyle(
                  fontWeight: FontWeight.w700,
                  color: figmaMaterialAccent(group.x),
                  fontSize: 12.sp,
                ),
              ),
            ),
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i >= data.length) return const SizedBox.shrink();
                  final name = data[i].material;
                  return Padding(
                    padding: EdgeInsets.only(top: 6.h),
                    child: Text(
                      name.length > 7 ? '${name.substring(0, 6)}…' : name,
                      style: TextStyle(
                        fontSize: 10.sp,
                        color: kFigmaCharcoalSoft,
                      ),
                    ),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 38,
                getTitlesWidget: (v, meta) {
                  if (v == meta.max) return const SizedBox.shrink();
                  return Text('${v.toInt()}g',
                      style: TextStyle(
                        fontSize: 9.sp,
                        color: kFigmaCharcoalSoft,
                      ));
                },
              ),
            ),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: maxY > 0 ? maxY / 4 : 25,
            getDrawingHorizontalLine: (_) => FlLine(
              color: kFigmaLine,
              strokeWidth: 1.w,
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(data.length, (i) {
            final accent = figmaMaterialAccent(i);
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: data[i].totalConsumedGrams,
                  color: accent,
                  width: 20.w,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(8.r)),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

/// Weekly health vs limit bar chart
class HealthLimitsChart extends StatelessWidget {
  final List<KMaterialStock> stocks;

  const HealthLimitsChart({super.key, required this.stocks});

  @override
  Widget build(BuildContext context) {
    final limited = stocks.where((s) => s.weeklyLimitGrams > 0).toList();
    if (limited.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: const Text('No weekly health limits configured', style: TextStyle(color: kFigmaCharcoalSoft)),
        ),
      );
    }

    return SizedBox(
      height: 220.h,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: 110,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => kFigmaCharcoal,
              getTooltipItem: (group, _, rod, barIndex) {
                final s = limited[group.x];
                return BarTooltipItem(
                  barIndex == 0
                      ? '${s.name}\nUsed: ${formatWeight(s.usedThisWeekGrams)}'
                      : 'Limit: ${formatWeight(s.weeklyLimitGrams)}',
                  TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w700,
                      color: kFigmaWhite),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i >= limited.length) return const SizedBox.shrink();
                  final name = limited[i].name;
                  return Padding(
                    padding: EdgeInsets.only(top: 6.h),
                    child: Text(
                      name.length > 6 ? '${name.substring(0, 5)}…' : name,
                      style: TextStyle(fontSize: 9.sp, color: kFigmaCharcoalSoft),
                    ),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (v, _) => Text(
                  '${v.toInt()}%',
                  style: TextStyle(fontSize: 9.sp, color: kFigmaCharcoalSoft),
                ),
              ),
            ),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: 25,
            getDrawingHorizontalLine: (_) => FlLine(
              color: kFigmaLine, strokeWidth: 1.w,
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(limited.length, (i) {
            final s = limited[i];
            final pct = s.weeklyUsedPercent.clamp(0.0, 100.0);
            final barColor = s.healthLevel == HealthLevel.exceeded
                ? kFigmaDanger
                : s.healthLevel == HealthLevel.warning
                    ? kFigmaGold
                    : kFigmaSage;
            return BarChartGroupData(
              x: i,
              groupVertically: false,
              barsSpace: 4,
              barRods: [
                BarChartRodData(
                  toY: pct,
                  color: barColor,
                  width: 18.w,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(6.r)),
                ),
                BarChartRodData(
                  toY: 100,
                  color: kFigmaCream2,
                  width: 18.w,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(6.r)),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class WeightSparkLine extends StatelessWidget {
  final List<KTimePoint> points;
  final int sensorIndex;
  final Color color;

  const WeightSparkLine({
    super.key,
    required this.points,
    required this.sensorIndex,
    this.color = kFigmaTerracotta,
  });

  @override
  Widget build(BuildContext context) {
    if (sensorIndex < 0) {
      return Center(child: Text('Sensor not assigned', style: TextStyle(color: kFigmaCharcoalSoft, fontSize: 12.sp)));
    }

    final filtered = points
        .where((p) => sensorIndex < p.values.length && p.values[sensorIndex] != null)
        .toList();
        
    if (filtered.isEmpty) {
      return Center(child: Text('Not enough data for trend', style: TextStyle(color: kFigmaCharcoalSoft, fontSize: 12.sp)));
    }

    if (filtered.length == 1) {
      // Fake a past data point so we can draw a flat line (indicates steady state)
      final p = filtered.first;
      final pastPoint = KTimePoint(
        time: p.time.subtract(const Duration(days: 1)),
        values: p.values,
      );
      filtered.insert(0, pastPoint);
    }

    final sorted = List<KTimePoint>.from(filtered)..sort((a, b) => a.time.compareTo(b.time));
    final spots = sorted.map((p) {
      return FlSpot(p.time.millisecondsSinceEpoch.toDouble(), p.values[sensorIndex]!);
    }).toList();

    double minX = spots.first.x;
    double maxX = spots.last.x;
    if (minX == maxX) {
      minX -= 60000; // subtract a minute if they are perfectly identical
      maxX += 60000;
    }

    return LineChart(
      LineChartData(
        minX: minX,
        maxX: maxX,
        gridData: const FlGridData(show: false),
        titlesData: FlTitlesData(
          show: true,
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (value, meta) {
                final dt = DateTime.fromMillisecondsSinceEpoch(value.toInt());
                const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                final text = days[dt.weekday - 1];
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(text, style: TextStyle(color: kFigmaCharcoalSoft, fontSize: 10.sp)),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.35,
            color: color,
            barWidth: 2.w,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) =>
                FlDotCirclePainter(
                  radius: 4,
                  color: color,
                  strokeWidth: 2,
                  strokeColor: kFigmaWhite,
                ),
            ),
            belowBarData: BarAreaData(
              show: true,
              color: color.withValues(alpha: 0.15),
            ),
          ),
        ],
        lineTouchData: const LineTouchData(enabled: false),
      ),
    );
  }
}
