import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../widgets/pairing_widget.dart';
import '../../providers/kitchen_store.dart';
import '../../core/theme/colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/kitchen_models.dart';
import '../../widgets/kit.dart';
import '../../widgets/kitchen_widgets.dart';
import '../../widgets/figma_components.dart';
import '../material_analysis_screen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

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
    } else if (store.devicesAsync case AsyncError(message: final err)) {
      return _ErrorRetryWidget(
        error: err,
        onRetry: () => store.loadConsumption(_range, date: _selectedDate?.toIso8601String()),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(_selectedDate != null 
            ? 'Health Monitor - ${shortDateWithDay(_selectedDate!)}'
            : 'Health Monitor',
            style: TextStyle(fontWeight: FontWeight.w800, color: Theme.of(context).textTheme.bodyLarge?.color)),
        actions: [
          if (_selectedDate != null)
            IconButton(
              icon: Icon(Icons.clear, size: 20.sp, color: Theme.of(context).iconTheme.color),
              tooltip: 'Clear date filter',
              onPressed: () {
                setState(() => _selectedDate = null);
                store.loadConsumption(_range);
              },
            ),
          IconButton(
            icon: Icon(
              _selectedDate != null ? Icons.calendar_month : Icons.calendar_today_outlined,
              color: _selectedDate != null ? kFigmaTerracotta : Theme.of(context).iconTheme.color,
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
      ),
      body: RefreshIndicator(
        onRefresh: () => store.loadConsumption(_range, date: _selectedDate?.toIso8601String()),
        color: kFigmaTerracotta,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
          children: [
            _RangePicker(
              selected: _range,
              onChanged: (r) {
                setState(() => _range = r);
                store.loadConsumption(r, date: _selectedDate?.toIso8601String());
              },
            ),
            SizedBox(height: 16.h),
            ..._buildContent(context, store),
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
        padding: EdgeInsets.only(bottom: 16.h),
        child: Text(
          DateFormat('EEEE').format(dateToUse),
          style: TextStyle(
            fontSize: 42.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.0,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
      ));
    }

    // ── Quick Stats Metrics ───────────────────────────────────────────────
    final inventory = store.inventoryAsync is AsyncData<List<KMaterialStock>> 
        ? (store.inventoryAsync as AsyncData<List<KMaterialStock>>).value 
        : <KMaterialStock>[];
    
    final activity = store.activityAsync is AsyncData<List<KEvent>> 
        ? (store.activityAsync as AsyncData<List<KEvent>>).value 
        : <KEvent>[];

    if (inventory.isNotEmpty || activity.isNotEmpty) {
      widgets.addAll([
        QuickStatsRow(inventory: inventory, activity: activity),
        SizedBox(height: 20.h),
      ]);
    } else if (store.inventoryAsync is AsyncLoading) {
      widgets.addAll([
        ShimmerBlock(height: 72.h, radius: 16.r),
        SizedBox(height: 20.h),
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
          widgets.add(Padding(
            padding: EdgeInsets.only(bottom: 12.h),
            child: const _InlineErrorChip(message: 'Showing live data — historical sync failed'),
          ));
        }

        widgets.add(Padding(
          padding: EdgeInsets.only(bottom: 12.h),
          child: Text('Per-Material Health',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16.sp, color: Theme.of(context).textTheme.bodyLarge?.color)),
        ));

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
            SizedBox(height: 12.h)
          ]);
        }
      }
    } else if (store.inventoryAsync case AsyncLoading()) {
      widgets.addAll([
        ShimmerBlock(height: 130.h, radius: 20.r),
        SizedBox(height: 12.h),
        ShimmerBlock(height: 130.h, radius: 20.r),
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

class _InlineErrorChip extends StatelessWidget {
  final String message;
  const _InlineErrorChip({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: kFigmaGold.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: kFigmaGold.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, size: 16.sp, color: kFigmaGold),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700, color: kFigmaGold),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorRetryWidget extends StatelessWidget {
  final Object? error;
  final VoidCallback onRetry;
  final bool compact;

  const _ErrorRetryWidget({required this.onRetry, this.error, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.wifi_off_rounded, size: compact ? 36.sp : 56.sp, color: kFigmaDanger.withValues(alpha: 0.7)),
        SizedBox(height: compact ? 10.h : 16.h),
        Text(
          'Couldn\'t reach the server',
          style: TextStyle(
            fontSize: compact ? 15.sp : 18.sp,
            fontWeight: FontWeight.w800,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          'Check your connection and try again.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.sp, color: Theme.of(context).textTheme.bodySmall?.color),
        ),
        SizedBox(height: compact ? 12.h : 20.h),
        FigmaPrimaryButton(
          onPressed: onRetry,
          text: 'Retry',
        ),
      ],
    );

    if (compact) {
      return Padding(padding: EdgeInsets.symmetric(vertical: 24.h), child: Center(child: content));
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(child: Padding(padding: EdgeInsets.all(32.w), child: content)),
    );
  }
}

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

  factory _HealthVisuals.from(KMaterialStock stock, BuildContext context) {
    final ratio = stock.weeklyLimitGrams > 0
        ? stock.usedThisWeekGrams / stock.weeklyLimitGrams
        : 0.0;

    final (label, color) = switch (stock.healthLevel) {
      HealthLevel.exceeded => ('EXCEEDED', kFigmaDanger),
      HealthLevel.warning => ('WARNING', kFigmaGold),
      HealthLevel.good => ('HEALTHY', kFigmaSage),
      HealthLevel.noLimit => ('NO LIMIT', Theme.of(context).brightness == Brightness.dark ? Colors.white30 : kFigmaCharcoalSoft),
    };

    return _HealthVisuals(
      statusLabel: label,
      statusColor: color,
      isNearLimit: stock.healthLevel == HealthLevel.warning,
      usageRatio: ratio,
    );
  }
}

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
    const accents = [kFigmaTerracotta, kFigmaSage, kFigmaGold, kFigmaTerraDeep];
    final accent = accents[index % accents.length];
    final visuals = _HealthVisuals.from(stock, context);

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
      child: FigmaCard(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ─────────────────────────────────────────────────────────
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(10.w),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.favorite_rounded, color: accent, size: 20.sp),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    stock.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 18.sp,
                      letterSpacing: -0.5,
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: visuals.statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    visuals.statusLabel,
                    style: TextStyle(
                      color: visuals.statusColor,
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 20.h),

            // ── Health Limits ──────────────────────────────────────────────────
            if (stock.weeklyLimitGrams > 0) ...[
              Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
                decoration: BoxDecoration(
                  color: visuals.statusColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(color: visuals.statusColor.withValues(alpha: 0.15)),
                ),
                child: Row(
                  children: [
                    LiquidBowl(
                      fraction: stock.healthFraction,
                      color: visuals.statusColor,
                      size: 80.w,
                    ),
                    SizedBox(width: 16.w),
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
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context).textTheme.bodySmall?.color,
                                ),
                              ),
                              Text(
                                '${formatWeight(stock.usedThisWeekGrams)} / ${formatWeight(stock.weeklyLimitGrams)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: visuals.statusColor,
                                  fontSize: 14.sp,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            stock.weeklyLimitBreached
                                ? '⚠ Exceeded by ${formatWeight(stock.usedThisWeekGrams - stock.weeklyLimitGrams)}!'
                                : visuals.isNearLimit
                                    ? 'Careful! You are almost at your limit.'
                                    : 'Great job! You are on track. ${formatWeight(stock.weeklyLimitGrams - stock.usedThisWeekGrams)} remaining.',
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: visuals.statusColor,
                              fontWeight: FontWeight.w700,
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
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark ? kFigmaCharcoalSoft : kFigmaCream2,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 18.sp, color: Theme.of(context).iconTheme.color),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        'No weekly health limit set for this material.',
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            ],

            SizedBox(height: 20.h),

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
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.bodySmall?.color)),
          SizedBox(height: 4.h),
          Text(value,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16.sp, color: color)),
        ],
      ),
    );
  }
}

class _RangePicker extends StatelessWidget {
  final String selected;
  final void Function(String) onChanged;

  const _RangePicker({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const options = [('Day', 'day'), ('Week', 'week'), ('Month', 'month')];
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
      child: Row(
        children: options.map((opt) {
          final isActive = selected == opt.$2;
          return Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: GestureDetector(
              onTap: () => onChanged(opt.$2),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: isActive ? kFigmaTerracotta : Colors.transparent,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: isActive ? kFigmaTerracotta : Theme.of(context).dividerColor,
                  ),
                ),
                child: Text(
                  opt.$1,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: isActive ? kFigmaWhite : Theme.of(context).textTheme.bodySmall?.color,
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