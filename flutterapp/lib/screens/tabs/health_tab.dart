import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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
import '../../l10n/app_localizations.dart';

/// HEALTH TAB — dual system: weekly intake vs configured limits
class HealthTab extends StatefulWidget {
  const HealthTab({super.key});

  @override
  State<HealthTab> createState() => _HealthTabState();
}

class _HealthTabState extends State<HealthTab> {
  String _range = 'day';
  DateTime? _selectedDate;

  Future<void> _showStyledDatePicker(BuildContext context, KitchenStore store) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final initialDate = _selectedDate ?? DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: (isDark ? ThemeData.dark() : ThemeData.light()).copyWith(
            colorScheme: ColorScheme(
              brightness: isDark ? Brightness.dark : Brightness.light,
              primary: kFigmaTerracotta,
              onPrimary: kFigmaWhite,
              secondary: kFigmaSage,
              onSecondary: kFigmaWhite,
              error: kFigmaDanger,
              onError: kFigmaWhite,
              surface: isDark ? kFigmaDarkCard : kFigmaWhite,
              onSurface: isDark ? kFigmaWhite : kFigmaCharcoal,
            ),
            dialogTheme: DialogThemeData(
              backgroundColor: isDark ? kFigmaDarkCard : kFigmaWhite,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28.r),
                side: BorderSide(
                  color: isDark ? kFigmaDarkLine : kFigmaLine,
                ),
              ),
              elevation: 12,
            ),
            datePickerTheme: DatePickerThemeData(
              backgroundColor: isDark ? kFigmaDarkCard : kFigmaWhite,
              headerBackgroundColor: const Color(0xFF38A3A5),
              headerForegroundColor: kFigmaWhite,
              headerHeadlineStyle: GoogleFonts.fraunces(
                fontSize: 24.sp,
                fontWeight: FontWeight.w700,
                color: kFigmaWhite,
              ),
              dayStyle: GoogleFonts.workSans(
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
              ),
              weekdayStyle: GoogleFonts.workSans(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
              ),
              yearStyle: GoogleFonts.fraunces(
                fontSize: 16.sp,
                fontWeight: FontWeight.w600,
              ),
              todayBorder: BorderSide(
                color: isDark ? const Color(0xFF64DFDF) : kFigmaTerracotta,
                width: 1.5,
              ),
              todayForegroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return kFigmaWhite;
                }
                return isDark ? const Color(0xFF64DFDF) : kFigmaTerracotta;
              }),
              todayBackgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return kFigmaTerracotta;
                }
                return isDark 
                    ? const Color(0xFF64DFDF).withValues(alpha: 0.2) 
                    : kFigmaTerracotta.withValues(alpha: 0.1);
              }),
              dayForegroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return kFigmaWhite;
                }
                if (states.contains(WidgetState.disabled)) {
                  return isDark ? Colors.white24 : Colors.black26;
                }
                return isDark ? kFigmaWhite : kFigmaCharcoal;
              }),
              dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return kFigmaTerracotta;
                }
                return Colors.transparent;
              }),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28.r),
              ),
              confirmButtonStyle: TextButton.styleFrom(
                foregroundColor: kFigmaTerracotta,
                textStyle: GoogleFonts.workSans(
                  fontWeight: FontWeight.w700,
                  fontSize: 14.sp,
                ),
              ),
              cancelButtonStyle: TextButton.styleFrom(
                foregroundColor: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                textStyle: GoogleFonts.workSans(
                  fontWeight: FontWeight.w600,
                  fontSize: 14.sp,
                ),
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() => _selectedDate = picked);
      store.loadConsumption(_range, date: picked.toIso8601String());
    }
  }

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

    final dateToUse = _selectedDate ?? DateTime.now();
    final headerTitle = _selectedDate != null 
        ? 'Health Monitor - ${shortDateWithDay(_selectedDate!)}'
        : 'Health Monitor';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: RefreshIndicator(
        onRefresh: () => store.loadConsumption(_range, date: _selectedDate?.toIso8601String()),
        color: kFigmaSage,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        child: CustomScrollView(
          slivers: [
            // Sticky Gradient Banner Header
            // Sticky but Floating Gradient Card Header
            SliverAppBar(
              pinned: true,
              expandedHeight: 200.h,
              toolbarHeight: 200.h,
              collapsedHeight: 200.h,
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              elevation: 0,
              flexibleSpace: SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 8.h),
                  child: Container(
                    padding: EdgeInsets.all(20.w),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF38A3A5), Color(0xFF22577A)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28.r),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF22577A).withValues(alpha: 0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        )
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                headerTitle,
                                style: GoogleFonts.fraunces(
                                  fontSize: 20.sp,
                                  fontWeight: FontWeight.w700,
                                  color: kFigmaWhite,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                if (_selectedDate != null)
                                  GestureDetector(
                                    onTap: () {
                                      setState(() => _selectedDate = null);
                                      store.loadConsumption(_range);
                                    },
                                    child: Container(
                                      padding: EdgeInsets.all(6.w),
                                      decoration: BoxDecoration(color: kFigmaWhite.withValues(alpha: 0.2), shape: BoxShape.circle),
                                      child: Icon(Icons.clear, size: 18.sp, color: kFigmaWhite),
                                    ),
                                  ),
                                if (_selectedDate != null) SizedBox(width: 8.w),
                                GestureDetector(
                                  onTap: () => _showStyledDatePicker(context, store),
                                  child: Container(
                                    padding: EdgeInsets.all(8.w),
                                    decoration: BoxDecoration(
                                      color: _selectedDate != null ? kFigmaWhite : kFigmaWhite.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(12.r),
                                    ),
                                    child: Icon(
                                      _selectedDate != null ? Icons.calendar_month : Icons.calendar_today_outlined,
                                      size: 18.sp,
                                      color: _selectedDate != null ? const Color(0xFF22577A) : kFigmaWhite,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (_range == 'day') ...[
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat('EEEE').format(dateToUse),
                                style: GoogleFonts.fraunces(
                                  fontSize: 34.sp,
                                  fontWeight: FontWeight.w800,
                                  color: kFigmaWhite,
                                  letterSpacing: -1.0,
                                  height: 1.0,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                DateFormat('MMMM d, yyyy').format(dateToUse),
                                style: GoogleFonts.workSans(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                  color: kFigmaWhite.withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ),
                        ] else if (_range == 'month') ...[
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat('MMMM yyyy').format(dateToUse),
                                style: GoogleFonts.fraunces(
                                  fontSize: 32.sp,
                                  fontWeight: FontWeight.w800,
                                  color: kFigmaWhite,
                                  letterSpacing: -1.0,
                                  height: 1.0,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                'Monthly Intake Summary',
                                style: GoogleFonts.workSans(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                  color: kFigmaWhite.withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ),
                        ] else if (_range == 'week') ...[
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'This Week',
                                style: GoogleFonts.fraunces(
                                  fontSize: 34.sp,
                                  fontWeight: FontWeight.w800,
                                  color: kFigmaWhite,
                                  letterSpacing: -1.0,
                                  height: 1.0,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                '${DateFormat('MMM d').format(dateToUse.subtract(Duration(days: dateToUse.weekday - 1)))} - ${DateFormat('MMM d, yyyy').format(dateToUse.add(Duration(days: 7 - dateToUse.weekday)))}',
                                style: GoogleFonts.workSans(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                  color: kFigmaWhite.withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Sticky Tabs Container
            if (_selectedDate == null)
              SliverPersistentHeader(
                pinned: true,
                delegate: _StickyTabBarDelegate(
                  height: 64.h,
                  child: Container(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    padding: EdgeInsets.only(left: 24.w, right: 24.w, top: 16.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _RangePicker(
                          selected: _range,
                          onChanged: (r) {
                            setState(() => _range = r);
                            store.loadConsumption(r, date: _selectedDate?.toIso8601String());
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Overlapping Cards Container
            SliverPadding(
              padding: EdgeInsets.only(left: 24.w, right: 24.w, top: 16.h, bottom: 64.h),
              sliver: SliverList(
                delegate: SliverChildListDelegate(_buildContent(context, store)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildContent(BuildContext context, KitchenStore store) {
    final widgets = <Widget>[];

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
        final hs = store.userSettings.householdSize > 0 ? store.userSettings.householdSize : 1;
        List<KMaterialStock> displayStocks = stocks.map((stock) => stock.copyWith(
          usedTodayGrams: stock.usedTodayGrams / hs,
          usedYesterdayGrams: stock.usedYesterdayGrams / hs,
          usedThisWeekGrams: stock.usedThisWeekGrams / hs,
        )).toList();

        if (store.consumptionAsync case AsyncData(value: final summaries)) {
          displayStocks = displayStocks.map((stock) {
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
              householdSize: store.userSettings.householdSize,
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

  Widget _buildStatChip(BuildContext context, IconData icon, String value, String label) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: kFigmaWhite.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: kFigmaWhite.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: kFigmaWhite, size: 16.sp),
          SizedBox(width: 8.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: GoogleFonts.workSans(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: kFigmaWhite,
                  height: 1.0,
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                label,
                style: GoogleFonts.workSans(
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w500,
                  color: kFigmaWhite.withValues(alpha: 0.8),
                  height: 1.0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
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

class _HealthCard extends StatefulWidget {
  final KMaterialStock stock;
  final int index;
  final String range;
  final int sensorIndex;
  final List<KTimePoint> history;
  final int householdSize;

  const _HealthCard({
    required this.stock, 
    required this.index, 
    required this.range,
    required this.sensorIndex,
    required this.history,
    required this.householdSize,
  });

  @override
  State<_HealthCard> createState() => _HealthCardState();
}

class _HealthCardState extends State<_HealthCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    const accents = [kFigmaTerracotta, kFigmaSage, kFigmaGold, kFigmaTerraDeep];
    final accent = accents[widget.index % accents.length];
    final visuals = _HealthVisuals.from(widget.stock, context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pctInt = (visuals.usageRatio * 100).round();

    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      decoration: BoxDecoration(
        color: isDark ? kFigmaDarkCard : kFigmaWhite,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: isDark ? kFigmaDarkLine : kFigmaLine,
          width: 1.2,
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        children: [
          // ── Horizontal Hero Capsule Bar ─────────────────────────────────────
          InkWell(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            borderRadius: BorderRadius.circular(20.r),
            child: Padding(
              padding: EdgeInsets.all(16.w),
              child: Row(
                children: [
                  // Icon Capsule
                  Container(
                    width: 44.w,
                    height: 44.w,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                      border: Border.all(color: accent.withValues(alpha: 0.25)),
                    ),
                    child: Center(
                      child: Icon(
                        _getMaterialIcon(widget.stock.name),
                        color: accent,
                        size: 22.sp,
                      ),
                    ),
                  ),
                  SizedBox(width: 14.w),

                  // Title & Status Subtext
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                widget.stock.name,
                                style: GoogleFonts.fraunces(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 18.sp,
                                  letterSpacing: -0.4,
                                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            SizedBox(width: 6.w),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                              decoration: BoxDecoration(
                                color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(6.r),
                              ),
                              child: Text(
                                'Slot #${widget.sensorIndex + 1}',
                                style: GoogleFonts.workSans(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 3.h),
                        Text(
                          widget.stock.weeklyLimitGrams > 0
                              ? widget.stock.weeklyLimitBreached
                                  ? 'Exceeded by ${formatWeight(widget.stock.usedThisWeekGrams - widget.stock.weeklyLimitGrams, compact: true)}'
                                  : visuals.isNearLimit
                                      ? 'Careful • $pctInt% consumed'
                                      : 'On track • ${formatWeight(widget.stock.weeklyLimitGrams - widget.stock.usedThisWeekGrams, compact: true)} left'
                              : 'No health limit set',
                          style: GoogleFonts.workSans(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w600,
                            color: visuals.statusColor,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),

                  // Weight Chip & Figma Badge
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (widget.stock.weeklyLimitGrams > 0)
                        Text(
                          formatWeight(widget.stock.usedThisWeekGrams, compact: true),
                          style: GoogleFonts.fraunces(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w800,
                            color: isDark ? kFigmaWhite : kFigmaCharcoal,
                          ),
                        ),
                      SizedBox(height: 2.h),
                      FigmaBadge(label: visuals.statusLabel, color: visuals.statusColor),
                    ],
                  ),
                  SizedBox(width: 8.w),
                  AnimatedRotation(
                    turns: _isExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 22.sp,
                      color: isDark ? Colors.white54 : kFigmaCharcoalSoft,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Expandable Drawer Content ───────────────────────────────────────
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
              child: Column(
                children: [
                  Divider(height: 1.h, color: isDark ? kFigmaDarkLine : kFigmaLine),
                  SizedBox(height: 14.h),
                  if (widget.stock.weeklyLimitGrams > 0) ...[
                    Row(
                      children: [
                        LiquidBowl(
                          fraction: visuals.usageRatio.clamp(0.0, 1.0),
                          color: visuals.statusColor,
                          size: 64.w,
                        ),
                        SizedBox(width: 16.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${widget.range == 'day' ? 'DAILY' : widget.range == 'week' ? 'WEEKLY' : 'MONTHLY'} INTAKE TARGET ${widget.householdSize > 1 ? '(PER PERSON)' : ''}',
                                style: GoogleFonts.workSans(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w700,
                                  color: visuals.statusColor,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                '${formatWeight(widget.stock.usedThisWeekGrams, compact: true)} / ${formatWeight(widget.stock.weeklyLimitGrams, compact: true)} ($pctInt%)',
                                style: GoogleFonts.fraunces(
                                  fontSize: 20.sp,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                  SizedBox(height: 12.h),

                  // Action Buttons Row (About Material & Open Analysis)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            showAboutMaterialSheet(
                              context,
                              widget.stock,
                              accent,
                              isDark,
                              widget.sensorIndex,
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: accent.withValues(alpha: 0.3)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                            padding: EdgeInsets.symmetric(vertical: 10.h),
                          ),
                          icon: Icon(Icons.info_outline_rounded, size: 15.sp, color: accent),
                          label: Text(
                            'About Material',
                            style: GoogleFonts.workSans(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            if (widget.range != 'week') {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(AppLocalizations.of(context)!.weeklyAnalysisError),
                                  behavior: SnackBarBehavior.floating,
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                              return;
                            }
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MaterialAnalysisScreen(
                                  initialStock: widget.stock,
                                  sensorIndex: widget.sensorIndex,
                                ),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accent,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                            padding: EdgeInsets.symmetric(vertical: 10.h),
                          ),
                          icon: Icon(Icons.analytics_outlined, size: 15.sp, color: kFigmaWhite),
                          label: Text(
                            'Full Analysis',
                            style: GoogleFonts.workSans(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: kFigmaWhite,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            crossFadeState: _isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 250),
          ),

          // ── Floating Bottom Timeline Chips ────────────────────────────────
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
            child: Row(
              children: [
                _FloatingTimelineChip(
                  label: 'TODAY',
                  value: formatWeight(widget.stock.usedTodayGrams, compact: true),
                  color: accent,
                ),
                SizedBox(width: 8.w),
                _FloatingTimelineChip(
                  label: 'YESTERDAY',
                  value: formatWeight(widget.stock.usedYesterdayGrams, compact: true),
                  color: accent,
                ),
                if (widget.range != 'day') ...[
                  SizedBox(width: 8.w),
                  _FloatingTimelineChip(
                    label: 'THIS WEEK',
                    value: formatWeight(widget.stock.usedThisWeekGrams, compact: true),
                    color: accent,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static IconData _getMaterialIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('salt')) return Icons.grain_rounded;
    if (lower.contains('sugar')) return Icons.cookie_outlined;
    if (lower.contains('oil')) return Icons.water_drop_rounded;
    if (lower.contains('rice') || lower.contains('wheat') || lower.contains('flour')) return Icons.grass_rounded;
    if (lower.contains('tea') || lower.contains('coffee')) return Icons.local_cafe_rounded;
    return Icons.monitor_heart_rounded;
  }
}

class _FloatingTimelineChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _FloatingTimelineChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 10.w),
        decoration: BoxDecoration(
          color: isDark ? kFigmaDarkElevated : kFigmaCream2,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: GoogleFonts.workSans(
                fontSize: 9.sp,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).textTheme.bodySmall?.color,
                letterSpacing: 0.4,
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              value,
              style: GoogleFonts.fraunces(
                fontSize: 14.sp,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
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

class _StickyTabBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double height;

  _StickyTabBarDelegate({required this.child, required this.height});

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _StickyTabBarDelegate oldDelegate) {
    return oldDelegate.height != height || oldDelegate.child != child;
  }
}