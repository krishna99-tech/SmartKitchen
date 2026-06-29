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

    // ── Top-level gate: distinguish "no device paired" from "fetch failed" ──
    // Conflating these used to be misleading — a transient AWS IoT Core / Lambda
    // hiccup would render the exact same "not paired" screen as a genuinely
    // unconfigured device, sending the user down the wrong troubleshooting path.
    if (store.devicesAsync case AsyncData(value: final list)) {
      if (list.isEmpty) return const NotPairedWidget();
    } else if (store.devicesAsync case AsyncError(message: final err)) {
      return _ErrorRetryWidget(
        error: err,
        onRetry: () => store.loadConsumption(_range, date: _selectedDate?.toIso8601String()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: () => store.loadConsumption(_range, date: _selectedDate?.toIso8601String()),
        color: Theme.of(context).primaryColor,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
                      tooltip: 'Clear date filter',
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
                    tooltip: 'Pick a date',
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

    // ── Quick Stats Metrics ───────────────────────────────────────────────
    if (store.scoreAsync case AsyncData(value: final score)) {
      widgets.addAll([
        QuickStatsRow(score: score),
        const SizedBox(height: 20),
      ]);
    } else if (store.scoreAsync case AsyncLoading()) {
      widgets.addAll([
        const ShimmerBlock(height: 72, radius: 16),
        const SizedBox(height: 20),
      ]);
    } else if (store.scoreAsync case AsyncError()) {
      widgets.addAll([
        const _InlineErrorChip(message: 'Could not load today\'s score'),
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
        } else if (store.consumptionAsync case AsyncError()) {
          // Historical overlay failed to load — fall back to live stock data
          // (already the default `displayStocks`) but let the user know the
          // numbers below may be stale rather than silently showing them as fact.
          widgets.add(const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: _InlineErrorChip(message: 'Showing live data — historical sync failed'),
          ));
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
    } else if (store.inventoryAsync case AsyncError()) {
      widgets.add(_ErrorRetryWidget(
        compact: true,
        error: null,
        onRetry: () => store.loadConsumption(_range, date: _selectedDate?.toIso8601String()),
      ));
    }

    return widgets;
  }
}

/// Small inline banner for partial/non-fatal load failures — doesn't block
/// the rest of the screen, just flags that something didn't sync.
class _InlineErrorChip extends StatelessWidget {
  final String message;
  const _InlineErrorChip({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: kHealthWarn.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kHealthWarn.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded, size: 16, color: kHealthWarn),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kHealthWarn),
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-screen retry state for fatal fetch errors (distinct from "not paired").
/// Used whenever an Async* union resolves to an error state we can't recover
/// from inline — e.g. an IoT Core / API Gateway timeout, not a config gap.
class _ErrorRetryWidget extends StatelessWidget {
  final Object? error;
  final VoidCallback onRetry;
  final bool compact;

  const _ErrorRetryWidget({required this.onRetry, this.error, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.wifi_off_rounded, size: compact ? 36 : 56, color: kHealthExceeded.withValues(alpha: 0.7)),
        SizedBox(height: compact ? 10 : 16),
        Text(
          'Couldn\'t reach the server',
          style: TextStyle(
            fontSize: compact ? 15 : 18,
            fontWeight: FontWeight.w800,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Check your connection and try again.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: isDark ? kTextSecDark : kTextSecLight),
        ),
        SizedBox(height: compact ? 12 : 20),
        FilledButton.tonalIcon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Retry'),
        ),
      ],
    );

    if (compact) {
      return Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: Center(child: content));
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(child: Padding(padding: const EdgeInsets.all(32), child: content)),
    );
  }
}

/// Bundles the derived presentation state for a material's health card so
/// it's computed exactly once instead of re-evaluating the same ratio in
/// four separate places (bowl color, text color, message color, badge).
class _HealthVisuals {
  final String statusLabel;
  final Color statusColor;
  final bool isNearLimit;
  final double usageRatio;

  const _HealthVisuals({
    required this.statusLabel,
    required this.statusColor,
    required this.isNearLimit,
    required this.usageRatio,
  });

  factory _HealthVisuals.from(KMaterialStock stock) {
    final ratio = stock.weeklyLimitGrams > 0
        ? stock.usedThisWeekGrams / stock.weeklyLimitGrams
        : 0.0;

    final (label, color) = switch (stock.healthLevel) {
      HealthLevel.exceeded => ('EXCEEDED', kHealthExceeded),
      HealthLevel.warning => ('WARNING', kHealthWarn),
      HealthLevel.good => ('HEALTHY', kHealthGood),
      HealthLevel.noLimit => ('NO LIMIT', kTextSecDark),
    };

    return _HealthVisuals(
      statusLabel: label,
      statusColor: color,
      isNearLimit: stock.healthLevel == HealthLevel.warning,
      usageRatio: ratio,
    );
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
    final visuals = _HealthVisuals.from(stock);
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
          border: Border.all(color: visuals.statusColor.withValues(alpha: 0.2), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: visuals.statusColor.withValues(alpha: 0.05),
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
                NeonBadge(label: visuals.statusLabel, color: visuals.statusColor),
              ],
            ),
            const SizedBox(height: 20),

            // ── Health Limits ──────────────────────────────────────────────────
            if (stock.weeklyLimitGrams > 0) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                decoration: BoxDecoration(
                  color: visuals.statusColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: visuals.statusColor.withValues(alpha: 0.15)),
                ),
                child: Row(
                  children: [
                    LiquidBowl(
                      fraction: stock.healthFraction,
                      color: visuals.statusColor,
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
                                  color: visuals.statusColor,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            stock.weeklyLimitBreached
                                ? '⚠ Exceeded by ${formatWeight(stock.usedThisWeekGrams - stock.weeklyLimitGrams)}!'
                                : visuals.isNearLimit
                                    ? 'Careful! You are almost at your limit.'
                                    : 'Great job! You are on track. ${formatWeight(stock.weeklyLimitGrams - stock.usedThisWeekGrams)} remaining.',
                            style: TextStyle(
                              fontSize: 12,
                              color: visuals.statusColor,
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

            ],

            const SizedBox(height: 20),

            // ── Mini Stats Footer ─────────────────────────────────────────────
            Row(
              children: [
                _MiniStat(label: 'Today', value: formatWeight(stock.usedTodayGrams), color: accent),
                _MiniStat(label: 'Yesterday', value: formatWeight(stock.usedYesterdayGrams), color: accent),
                if (range != 'day')
                  _MiniStat(label: 'This Week', value: formatWeight(stock.usedThisWeekGrams), color: accent),
              ],
            ),
          ],
        ),
      ),
    );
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