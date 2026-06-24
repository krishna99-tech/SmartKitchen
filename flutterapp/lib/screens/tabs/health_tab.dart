import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../widgets/pairing_widget.dart';
import '../../providers/kitchen_store.dart';
import '../../core/theme/colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/kitchen_models.dart';
import '../../widgets/kit.dart';
import '../../widgets/charts.dart';
import '../../widgets/kitchen_widgets.dart';
import '../material_analysis_screen.dart';

/// HEALTH TAB — dual system: weekly intake vs configured limits
class HealthTab extends StatefulWidget {
  const HealthTab({super.key});

  @override
  State<HealthTab> createState() => _HealthTabState();
}

class _HealthTabState extends State<HealthTab> {
  String _range = 'day';
  DateTime? _selectedDate;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();

    if (store.devicesAsync case AsyncData(value: final list)) {
      if (list.isEmpty) return const NotPairedWidget();
    } else if (store.devicesAsync case AsyncError()) {
      return const NotPairedWidget();
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: () => store.loadConsumption(_range, date: _selectedDate?.toIso8601String()),
        color: kNeonViolet,
        backgroundColor: kSurface01,
        child: CustomScrollView(
          slivers: [
              SliverAppBar(
                floating: true,
                snap: true,
                backgroundColor: Colors.transparent,
                title: Text(_selectedDate != null 
                    ? 'Health Monitor - ${shortDateWithDay(_selectedDate!)}'
                    : 'Health Monitor',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                actions: [
                  if (_selectedDate != null)
                    IconButton(
                      icon: const Icon(Icons.clear, size: 20),
                      onPressed: () {
                        setState(() => _selectedDate = null);
                        store.loadConsumption(_range);
                      },
                    ),
                  IconButton(
                    icon: Icon(
                      _selectedDate != null ? Icons.calendar_month : Icons.calendar_today_outlined,
                      color: _selectedDate != null ? kNeonCyan : null,
                    ),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate ?? DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setState(() => _selectedDate = picked);
                        store.loadConsumption(_range, date: picked.toIso8601String());
                      }
                    },
                  ),
                ],
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(50),
                  child: _RangePicker(
                    selected: _range,
                    onChanged: (r) {
                      setState(() => _range = r);
                      store.loadConsumption(r, date: _selectedDate?.toIso8601String());
                    },
                  ),
                ),
              ),

            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildListDelegate(
                  _buildContent(context, store),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildContent(BuildContext context, KitchenStore store) {
    final widgets = <Widget>[];

    // ── Big Day Name (if day range) ────────────────────────────────────────
    if (_range == 'day') {
      final dateToUse = _selectedDate ?? DateTime.now();
      widgets.add(Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Text(
          DateFormat('EEEE').format(dateToUse),
          style: const TextStyle(
            fontSize: 42,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.2,
            color: kNeonCyan,
          ),
        ),
      ));
    }

    // ── Kitchen Score ──────────────────────────────────────────────────────
    if (store.scoreAsync case AsyncData(value: final score)) {
      widgets.addAll([
        ScoreBanner(score: score),
        const SizedBox(height: 16),
        QuickStatsRow(score: score),
        const SizedBox(height: 20),
      ]);
    } else if (store.scoreAsync case AsyncLoading()) {
      widgets.addAll([
        const ShimmerBlock(height: 100, radius: 20),
        const SizedBox(height: 16),
        const ShimmerBlock(height: 72, radius: 16),
        const SizedBox(height: 20),
      ]);
    }
    if (store.inventoryAsync case AsyncData(value: final stocks)) {
      if (stocks.isEmpty) {
        widgets.add(const EmptyState(
          icon: Icons.favorite_border_rounded,
          title: 'No health data yet',
          subtitle: 'Configure weekly limits on your materials to track health.',
        ));
      } else {
        List<KMaterialStock> displayStocks = stocks.toList();
        
        // Override with historical/dynamic data if a date is selected and loaded
        if (store.consumptionAsync case AsyncData(value: final summaries)) {
          displayStocks = stocks.map((stock) {
            final summary = summaries.firstWhere(
              (s) => s.material == stock.name, 
              orElse: () => KConsumptionSummary(material: stock.name, totalConsumedGrams: 0, weeklyLimitGrams: stock.weeklyLimitGrams, limitExceeded: false)
            );
            
            final used = summary.totalConsumedGrams;
            final limit = summary.weeklyLimitGrams;
            final percent = limit > 0 ? (used / limit) * 100 : 0.0;
            
            return stock.copyWith(
              usedThisWeekGrams: used,
              weeklyLimitGrams: limit,
              weeklyLimitBreached: summary.limitExceeded,
              weeklyUsedPercent: percent,
            );
          }).toList();
        }

        // Detail Cards Section Title
        widgets.add(const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text('Per-Material Health',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        ));

        // Detail Cards
        for (int i = 0; i < displayStocks.length; i++) {
          final stock = displayStocks[i];
          final sensorIndex = store.activeDevice?.sensors.indexWhere((s) => s.materialName == stock.name) ?? i;
          widgets.addAll([
            _HealthCard(
              stock: stock, 
              index: i, 
              range: _range,
              sensorIndex: sensorIndex,
              history: store.consumptionHistory,
            ), 
            const SizedBox(height: 12)
          ]);
        }
      }
    } else if (store.inventoryAsync case AsyncLoading()) {
      widgets.addAll([
        const ShimmerBlock(height: 130, radius: 20),
        const SizedBox(height: 12),
        const ShimmerBlock(height: 130, radius: 20),
      ]);
    }

    return widgets;
  }
}

// Per-material health card
class _HealthCard extends StatelessWidget {
  final KMaterialStock stock;
  final int index;
  final String range;
  final int sensorIndex;
  final List<KTimePoint> history;

  const _HealthCard({
    required this.stock, 
    required this.index, 
    required this.range,
    required this.sensorIndex,
    required this.history,
  });

  @override
  Widget build(BuildContext context) {
    final accent = materialAccent(index);
    final (statusLabel, statusColor) = _statusStyle(stock.healthLevel);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MaterialAnalysisScreen(
              stock: stock,
              sensorIndex: sensorIndex,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? kSurface01.withValues(alpha: 0.8) : Colors.white.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: statusColor.withValues(alpha: 0.2), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: statusColor.withValues(alpha: 0.05),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ─────────────────────────────────────────────────────────
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.favorite_rounded, color: accent, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    stock.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      letterSpacing: -0.5,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                ),
                NeonBadge(label: statusLabel, color: statusColor),
              ],
            ),
            const SizedBox(height: 20),

            // ── Health Limits ──────────────────────────────────────────────────
            if (stock.weeklyLimitGrams > 0) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor.withValues(alpha: 0.15)),
                ),
                child: Row(
                  children: [
                    LiquidBowl(
                      fraction: stock.healthFraction,
                      color: stock.weeklyLimitBreached ? kHealthExceeded : (stock.usedThisWeekGrams / stock.weeklyLimitGrams > 0.8 ? Colors.orange : kHealthGood),
                      size: 80,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${range == 'day' ? 'Daily' : range == 'week' ? 'Weekly' : 'Monthly'} used',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? kTextSecDark : kTextSecLight,
                                ),
                              ),
                              Text(
                                '${formatWeight(stock.usedThisWeekGrams)} / ${formatWeight(stock.weeklyLimitGrams)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: stock.weeklyLimitBreached ? kHealthExceeded : (stock.usedThisWeekGrams / stock.weeklyLimitGrams > 0.8 ? Colors.orange : kHealthGood),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            stock.weeklyLimitBreached
                                ? '⚠ Exceeded by ${formatWeight(stock.usedThisWeekGrams - stock.weeklyLimitGrams)}!'
                                : (stock.usedThisWeekGrams / stock.weeklyLimitGrams > 0.8)
                                    ? 'Careful! You are almost at your limit.'
                                    : 'Great job! You are on track. ${formatWeight(stock.weeklyLimitGrams - stock.usedThisWeekGrams)} remaining.',
                            style: TextStyle(
                              fontSize: 12,
                              color: stock.weeklyLimitBreached ? kHealthExceeded : (stock.usedThisWeekGrams / stock.weeklyLimitGrams > 0.8 ? Colors.orange : kHealthGood),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 18, color: isDark ? kTextSecDark : kTextSecLight),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'No weekly health limit set for this material.',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark ? kTextSecDark : kTextSecLight,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              WeightSparkLine(
                points: history,
                sensorIndex: sensorIndex,
                color: accent,
              ),
            ],

            const SizedBox(height: 20),

            // ── Mini Stats Footer ─────────────────────────────────────────────
            Row(
              children: [
                _MiniStat(label: 'Today', value: formatWeight(stock.usedTodayGrams), color: accent),
                _MiniStat(label: 'Yesterday', value: formatWeight(stock.usedYesterdayGrams), color: accent),
                _MiniStat(label: 'This Week', value: formatWeight(stock.usedThisWeekGrams), color: accent),
              ],
            ),
          ],
        ),
      ),
    );
  }

  (String, Color) _statusStyle(HealthLevel l) {
    switch (l) {
      case HealthLevel.exceeded: return ('EXCEEDED', kHealthExceeded);
      case HealthLevel.warning:  return ('WARNING',  kHealthWarn);
      case HealthLevel.good:     return ('HEALTHY',  kHealthGood);
      case HealthLevel.noLimit:  return ('NO LIMIT', kTextSecDark);
    }
  }
}

class _MiniStat extends StatelessWidget {
  final String label, value;
  final Color color;
  const _MiniStat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: isDark ? kTextSecDark : kTextSecLight)),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: color)),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10, height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 10, color: kTextSecDark)),
        ],
      );
}

class _RangePicker extends StatelessWidget {
  final String selected;
  final void Function(String) onChanged;

  const _RangePicker({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const options = [('Day', 'day'), ('Week', 'week'), ('Month', 'month')];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: options.map((opt) {
          final isActive = selected == opt.$2;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onChanged(opt.$2),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: isActive ? kNeonViolet : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isActive ? kNeonViolet : const Color(0xFF2A3050),
                  ),
                ),
                child: Text(
                  opt.$1,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isActive ? Colors.white : kTextSecDark,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
