import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../core/theme/colors.dart';
import '../models/kitchen_models.dart';
import '../core/utils/formatters.dart';

/// Bar chart showing per-material consumption
class ConsumptionBarChart extends StatelessWidget {
  final List<KConsumptionSummary> data;

  const ConsumptionBarChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final maxY = data.fold<double>(0, (m, d) => d.totalConsumedGrams > m ? d.totalConsumedGrams : m) * 1.2;

    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY == 0 ? 100 : maxY,
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => isDark ? kSurface02 : Colors.white,
              getTooltipItem: (group, _, rod, __) => BarTooltipItem(
                '${data[group.x].material}\n${rod.toY.toStringAsFixed(0)}g',
                TextStyle(
                  fontWeight: FontWeight.w700,
                  color: materialAccent(group.x),
                  fontSize: 12,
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
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      name.length > 7 ? '${name.substring(0, 6)}…' : name,
                      style: TextStyle(
                        fontSize: 10,
                        color: isDark ? kTextSecDark : kTextSecLight,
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
                        fontSize: 9,
                        color: isDark ? kTextSecDark : kTextSecLight,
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
              color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.05),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(data.length, (i) {
            final accent = materialAccent(i);
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: data[i].totalConsumedGrams,
                  gradient: LinearGradient(
                    colors: [accent, accent.withValues(alpha: 0.5)],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                  width: 20,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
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
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No weekly health limits configured'),
        ),
      );
    }

    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: 110,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => kSurface02,
              getTooltipItem: (group, _, rod, barIndex) {
                final s = limited[group.x];
                return BarTooltipItem(
                  barIndex == 0
                      ? '${s.name}\nUsed: ${formatWeight(s.usedThisWeekGrams)}'
                      : 'Limit: ${formatWeight(s.weeklyLimitGrams)}',
                  const TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                      color: Colors.white),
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
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      name.length > 6 ? '${name.substring(0, 5)}…' : name,
                      style: const TextStyle(fontSize: 9, color: kTextSecDark),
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
                  style: const TextStyle(fontSize: 9, color: kTextSecDark),
                ),
              ),
            ),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: 25,
            getDrawingHorizontalLine: (_) => const FlLine(
              color: Color(0xFF1E2840), strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(limited.length, (i) {
            final s = limited[i];
            final pct = s.weeklyUsedPercent.clamp(0.0, 100.0);
            final barColor = s.healthLevel == HealthLevel.exceeded
                ? kHealthExceeded
                : s.healthLevel == HealthLevel.warning
                    ? kHealthWarn
                    : kHealthGood;
            return BarChartGroupData(
              x: i,
              groupVertically: false,
              barsSpace: 4,
              barRods: [
                BarChartRodData(
                  toY: pct,
                  color: barColor,
                  width: 18,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                ),
                BarChartRodData(
                  toY: 100,
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 18,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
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
    this.color = kNeonViolet,
  });

  @override
  Widget build(BuildContext context) {
    if (sensorIndex < 0) {
      return const SizedBox(
        height: 60,
        child: Center(child: Text('Sensor not assigned', style: TextStyle(color: Colors.grey, fontSize: 12))),
      );
    }

    final filtered = points
        .where((p) => sensorIndex < p.values.length && p.values[sensorIndex] != null)
        .toList();
        
    if (filtered.length < 2) {
      return const SizedBox(
        height: 60,
        child: Center(child: Text('Not enough data for trend', style: TextStyle(color: Colors.grey, fontSize: 12))),
      );
    }

    final spots = filtered.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.values[sensorIndex]!);
    }).toList();

    return SizedBox(
      height: 60,
      child: LineChart(
        LineChartData(
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: color,
              barWidth: 2,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    color.withValues(alpha: 0.25),
                    color.withValues(alpha: 0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
          lineTouchData: const LineTouchData(enabled: false),
        ),
      ),
    );
  }
}
