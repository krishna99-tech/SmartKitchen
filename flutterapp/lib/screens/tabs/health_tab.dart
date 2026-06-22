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
      if (list.isEmpty) return const NoPairingScreen();
    } else if (store.devicesAsync case AsyncError()) {
      return const NoPairingScreen();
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
    // ── Health limit overview chart ────────────────────────────────────────
    widgets.add(Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text('${_range == 'day' ? 'Daily' : _range == 'week' ? 'Weekly' : 'Monthly'} Intake vs Limits',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
    ));

    if (store.inventoryAsync case AsyncData(value: final stocks)) {
      if (stocks.isEmpty) {
        widgets.add(EmptyState(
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

        // Top Chart
        widgets.addAll([
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                HealthLimitsChart(stocks: displayStocks),
                const SizedBox(height: 8),
                Row(children: [
                  _Legend(color: kHealthGood,     label: 'Good'),
                  const SizedBox(width: 12),
                  _Legend(color: kHealthWarn,     label: 'Warning (80%)'),
                  const SizedBox(width: 12),
                  _Legend(color: kHealthExceeded, label: 'Exceeded'),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ]);

        // Detail Cards Section Title
        widgets.add(const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text('Per-Material Health',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        ));

        // Detail Cards
        for (int i = 0; i < displayStocks.length; i++) {
          widgets.addAll([_HealthCard(stock: displayStocks[i], index: i, range: _range), const SizedBox(height: 12)]);
        }
      }
    } else if (store.inventoryAsync case AsyncLoading()) {
      widgets.addAll([
        const ShimmerBlock(height: 130, radius: 20),
        const SizedBox(height: 12),
        const ShimmerBlock(height: 130, radius: 20),
      ]);
    }

    // ── Consumption chart ─────────────────────────────────────────────────
    if (store.consumptionAsync case AsyncData(value: final list) when list.isNotEmpty) {
      widgets.addAll([
        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text('Consumption This Period',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        ),
        GlassCard(child: ConsumptionBarChart(data: list)),
        const SizedBox(height: 20),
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

  const _HealthCard({required this.stock, required this.index, required this.range});

  @override
  Widget build(BuildContext context) {
    final accent = materialAccent(index);
    final (statusLabel, statusColor) = _statusStyle(stock.healthLevel);

    return GlassCard(
      borderColor: statusColor.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.favorite_rounded, color: accent, size: 20),
              const SizedBox(width: 8),
              Text(stock.name,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              const Spacer(),
              NeonBadge(label: statusLabel, color: statusColor),
            ],
          ),
          const SizedBox(height: 14),

          if (stock.weeklyLimitGrams > 0) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${range == 'day' ? 'Daily' : range == 'week' ? 'Weekly' : 'Monthly'} used', style: Theme.of(context).textTheme.bodyMedium),
                Text(
                  '${formatWeight(stock.usedThisWeekGrams)} / ${formatWeight(stock.weeklyLimitGrams)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            KProgressBar(fraction: stock.healthFraction, color: statusColor, height: 8),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${fmtPct(stock.weeklyUsedPercent)} of weekly limit used',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  stock.weeklyLimitBreached
                      ? '⚠ Exceeded by ${formatWeight(stock.usedThisWeekGrams - stock.weeklyLimitGrams)}'
                      : '${formatWeight(stock.weeklyLimitGrams - stock.usedThisWeekGrams)} remaining',
                  style: TextStyle(
                    fontSize: 11,
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ] else ...[
            Text(
              'No weekly health limit set for this material.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],

          const Divider(height: 20),
          Row(
            children: [
              _MiniStat(label: todayWithDay(), value: formatWeight(stock.usedTodayGrams)),
              _MiniStat(label: yesterdayWithDay(), value: formatWeight(stock.usedYesterdayGrams)),
              _MiniStat(label: 'This Week', value: formatWeight(stock.usedThisWeekGrams)),
            ],
          ),
        ],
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
  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            Text(value,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          ],
        ),
      );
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
