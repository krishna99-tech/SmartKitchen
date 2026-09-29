import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../widgets/pairing_widget.dart';
import '../../providers/kitchen_store.dart';
import '../../core/theme/colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/kitchen_models.dart';
import '../../widgets/kit.dart';
import '../../widgets/figma_components.dart';

import '../shopping_screen.dart';
import '../material_analysis_screen.dart';

/// INVENTORY TAB — stock levels, refill predictions, shopping list
class InventoryTab extends StatefulWidget {
  const InventoryTab({super.key});

  @override
  State<InventoryTab> createState() => _InventoryTabState();
}

class _InventoryTabState extends State<InventoryTab> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();

    if (store.devicesAsync case AsyncData(value: final list)) {
      if (list.isEmpty) return const NotPairedWidget();
    } else if (store.devicesAsync case AsyncError()) {
      return const NotPairedWidget();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Background Content (Spans Full Screen to scroll under header)
          TabBarView(
            controller: _tabCtrl,
            children: [
              RefreshIndicator(
                onRefresh: store.refreshAll,
                color: kFigmaTerracotta,
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                child: _StockLevelsView(store: store),
              ),
              const ShoppingScreen(isEmbedded: true),
            ],
          ),
          
          // Floating Glassmorphic Header
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  padding: EdgeInsets.only(
                    top: MediaQuery.of(context).padding.top + 16.h,
                    left: 20.w,
                    right: 20.w,
                    bottom: 12.h,
                  ),
                  decoration: BoxDecoration(
                    color: (isDark ? kFigmaDarkBg : kFigmaWhite).withValues(alpha: 0.75),
                    border: Border(
                      bottom: BorderSide(
                        color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Pantry Inventory',
                            style: GoogleFonts.fraunces(
                              fontSize: 22.sp,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              color: Theme.of(context).textTheme.bodyLarge?.color,
                            ),
                          ),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                            decoration: BoxDecoration(
                              color: kFigmaTerracotta.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12.r),
                              border: Border.all(color: kFigmaTerracotta.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.scale_rounded, size: 14.sp, color: kFigmaTerracotta),
                                SizedBox(width: 4.w),
                                Text(
                                  'Live Weight Mesh',
                                  style: GoogleFonts.workSans(
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w800,
                                    color: kFigmaTerracotta,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 14.h),
                      TabBar(
                        controller: _tabCtrl,
                        indicatorColor: kFigmaTerracotta,
                        labelColor: isDark ? kFigmaWhite : kFigmaCharcoal,
                        unselectedLabelColor: Theme.of(context).textTheme.bodySmall?.color,
                        indicatorSize: TabBarIndicatorSize.label,
                        dividerColor: Colors.transparent,
                        labelStyle: GoogleFonts.workSans(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.sp,
                        ),
                        unselectedLabelStyle: GoogleFonts.workSans(
                          fontWeight: FontWeight.w500,
                          fontSize: 14.sp,
                        ),
                        tabs: const [
                          Tab(text: 'Stock Levels'),
                          Tab(text: 'Shopping List'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Stock Levels View ─────────────────────────────────────────────────────────

class _StockLevelsView extends StatelessWidget {
  final KitchenStore store;
  const _StockLevelsView({required this.store});

  @override
  Widget build(BuildContext context) {
    return switch (store.inventoryAsync) {
      AsyncLoading() => Padding(
          padding: EdgeInsets.all(16.w),
          child: const DashboardSkeleton(),
        ),
      AsyncData(value: final list) when list.isEmpty => const EmptyState(
          icon: Icons.inventory_2_outlined,
          title: 'No inventory data',
          subtitle: 'Connect your kitchen scale and configure sensors.',
        ),
      AsyncData(value: final stocks) => ListView.separated(
          padding: EdgeInsets.only(top: 190.h, bottom: 100.h, left: 20.w, right: 20.w),
          itemCount: stocks.length + 1, // +1 for summary header
          separatorBuilder: (_, __) => SizedBox(height: 16.h),
          itemBuilder: (ctx, i) {
            if (i == 0) return _InventorySummary(stocks: stocks);
            final stock = stocks[i - 1];
            final KPrediction? pred;
            if (store.predictionsAsync case AsyncData(value: final p)) {
              pred = p.where((x) => x.material == stock.name).firstOrNull;
            } else {
              pred = null;
            }
            return _StockDetailCard(stock: stock, pred: pred, colorIndex: i - 1);
          },
        ),
      AsyncError(message: final msg) => EmptyState(
          icon: Icons.error_outline,
          title: 'Failed to load inventory',
          subtitle: msg,
          onAction: store.refreshAll,
        ),
      _ => const SizedBox.shrink(),
    };
  }
}

// ── REDESIGNED INVENTORY SUMMARY BANNER ─────────────────────────────────────

class _InventorySummary extends StatelessWidget {
  final List<KMaterialStock> stocks;
  const _InventorySummary({required this.stocks});

  @override
  Widget build(BuildContext context) {
    final critical = stocks.where((s) => s.inventoryLevel == InventoryLevel.critical).length;
    final low      = stocks.where((s) => s.inventoryLevel == InventoryLevel.low).length;
    final ok       = stocks.where((s) => s.inventoryLevel == InventoryLevel.full || s.inventoryLevel == InventoryLevel.medium).length;

    final statusColor = critical > 0 ? kFigmaDanger : low > 0 ? kFigmaGold : kFigmaSage;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: isDark ? kFigmaDarkCard : kFigmaCream2,
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8.w),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.donut_small_rounded, size: 18.sp, color: statusColor),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    'Pantry Health Index',
                    style: GoogleFonts.workSans(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w800,
                      color: isDark ? kFigmaWhite : kFigmaCharcoal,
                    ),
                  ),
                ],
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                ),
                child: Text(
                  '${stocks.length} Items Logged',
                  style: GoogleFonts.workSans(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              Expanded(
                child: _buildSummaryMetricChip('Adequate', '$ok', kFigmaSage, isDark),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: _buildSummaryMetricChip('Low Stock', '$low', kFigmaGold, isDark),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: _buildSummaryMetricChip('Critical', '$critical', kFigmaDanger, isDark),
              ),
            ],
          ),
        ],
      ),
    ).animate().fade(duration: 400.ms).slideY(begin: 0.1);
  }

  Widget _buildSummaryMetricChip(String label, String count, Color color, bool isDark) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: (isDark ? kFigmaDarkBg : kFigmaWhite),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            count,
            style: GoogleFonts.fraunces(
              fontSize: 20.sp,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            label,
            style: GoogleFonts.workSans(
              fontSize: 10.sp,
              fontWeight: FontWeight.w600,
              color: isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft,
            ),
          ),
        ],
      ),
    );
  }
}

// ── REDESIGNED HIGH-END STOCK DETAIL CARD ───────────────────────────────────

class _StockDetailCard extends StatelessWidget {
  final KMaterialStock stock;
  final KPrediction?   pred;
  final int            colorIndex;

  const _StockDetailCard({
    required this.stock,
    this.pred,
    required this.colorIndex,
  });

  @override
  Widget build(BuildContext context) {
    final invLevel = stock.inventoryLevel;
    final invColor = _invColor(invLevel);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final percentage = (stock.fillFraction * 100).clamp(0, 100).toInt();

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => MaterialAnalysisScreen(
              initialStock: stock,
              sensorIndex: colorIndex,
            ),
          ),
        );
      },
      child: Container(
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          color: isDark ? kFigmaDarkCard : kFigmaCream2,
          borderRadius: BorderRadius.circular(24.r),
          border: Border.all(
            color: invLevel == InventoryLevel.critical || invLevel == InventoryLevel.low
                ? invColor.withValues(alpha: 0.5)
                : (isDark ? kFigmaDarkLine : kFigmaLine),
            width: invLevel == InventoryLevel.critical ? 1.5.w : 1.w,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── TOP ROW: Liquid Bowl + Name + Status Badge ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Liquid Bowl with Percentage Badge
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    LiquidBowl(
                      fraction: stock.fillFraction,
                      color: invColor,
                      size: 64.w,
                    ),
                    Positioned(
                      bottom: -4.h,
                      right: -4.w,
                      child: Container(
                        padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                        decoration: BoxDecoration(
                          color: invColor,
                          borderRadius: BorderRadius.circular(8.r),
                          boxShadow: [
                            BoxShadow(color: invColor.withValues(alpha: 0.4), blurRadius: 6),
                          ],
                        ),
                        child: Text(
                          '$percentage%',
                          style: GoogleFonts.workSans(
                            fontSize: 9.sp,
                            fontWeight: FontWeight.w800,
                            color: kFigmaWhite,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(width: 16.w),

                // Name & Inventory Badge
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              stock.name,
                              style: GoogleFonts.fraunces(
                                fontWeight: FontWeight.w800,
                                fontSize: 20.sp,
                                letterSpacing: -0.5,
                                color: isDark ? kFigmaWhite : kFigmaCharcoal,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          FigmaBadge(label: _invLabel(invLevel), color: invColor),
                        ],
                      ),
                      SizedBox(height: 6.h),

                      // Grams Weight Display
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            formatWeight(stock.currentGrams, compact: true),
                            style: GoogleFonts.fraunces(
                              fontWeight: FontWeight.w800,
                              color: isDark ? kFigmaWhite : kFigmaCharcoal,
                              fontSize: 22.sp,
                              letterSpacing: -0.8,
                            ),
                          ),
                          Text(
                            ' / ${formatWeight(stock.capacityGrams, compact: true)} capacity',
                            style: GoogleFonts.workSans(
                              fontWeight: FontWeight.w600,
                              color: isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft,
                              fontSize: 12.sp,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            SizedBox(height: 16.h),

            // ── VISUAL PROGRESS METER BAR ──
            ClipRRect(
              borderRadius: BorderRadius.circular(8.r),
              child: LinearProgressIndicator(
                value: stock.fillFraction.clamp(0.0, 1.0),
                minHeight: 7.h,
                backgroundColor: isDark ? kFigmaDarkLine : kFigmaLine.withValues(alpha: 0.5),
                valueColor: AlwaysStoppedAnimation<Color>(invColor),
              ),
            ),

            SizedBox(height: 16.h),

            // ── AI FORECAST CAPSULE ──
            if (pred != null && pred!.dailyAvgGrams > 0) ...[
              Container(
                padding: EdgeInsets.all(14.w),
                decoration: BoxDecoration(
                  color: invColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: invColor.withValues(alpha: 0.2)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(6.w),
                      decoration: BoxDecoration(
                        color: invColor.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.auto_awesome_rounded, size: 16.sp, color: invColor),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AI REFILL PREDICTION',
                            style: GoogleFonts.workSans(
                              fontSize: 9.sp,
                              fontWeight: FontWeight.w800,
                              color: invColor,
                              letterSpacing: 0.8,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            'Burn rate ${formatWeight(pred!.dailyAvgGrams, compact: true)}/day. Restock by ${shortDate(DateTime.now().add(Duration(days: pred!.daysRemaining)))}.',
                            style: GoogleFonts.workSans(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w500,
                              color: isDark ? kFigmaWhite.withValues(alpha: 0.9) : kFigmaCharcoal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 14.h),
            ],

            // ── FOOTER: STATS & ACTION BUTTONS ──
            Container(
              padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 14.w),
              decoration: BoxDecoration(
                color: isDark ? kFigmaDarkElevated : kFigmaWhite,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
              ),
              child: Row(
                children: [
                  _MiniStat('USED TODAY', formatWeight(stock.usedTodayGrams, compact: true)),
                  _MiniStat('THIS WEEK', formatWeight(stock.usedThisWeekGrams, compact: true)),

                  // Deep Analysis Launcher
                  InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MaterialAnalysisScreen(
                            initialStock: stock,
                            sensorIndex: colorIndex,
                          ),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(10.r),
                    child: Container(
                      padding: EdgeInsets.all(8.w),
                      decoration: BoxDecoration(
                        color: isDark ? kFigmaDarkCard : kFigmaCream2,
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
                      ),
                      child: Icon(Icons.analytics_outlined, size: 16.sp, color: isDark ? kFigmaWhite : kFigmaCharcoal),
                    ),
                  ),
                  SizedBox(width: 8.w),

                  // Add to Cart Button
                  InkWell(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Added ${stock.name} to shopping list...')),
                      );
                    },
                    borderRadius: BorderRadius.circular(10.r),
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                      decoration: BoxDecoration(
                        color: invColor,
                        borderRadius: BorderRadius.circular(10.r),
                        boxShadow: [
                          BoxShadow(color: invColor.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4)),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_shopping_cart_rounded, size: 14.sp, color: kFigmaWhite),
                          SizedBox(width: 4.w),
                          Text(
                            'ADD',
                            style: GoogleFonts.workSans(
                              fontWeight: FontWeight.w800,
                              fontSize: 11.sp,
                              color: kFigmaWhite,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ).animate().fade(duration: 400.ms).slideY(begin: 0.1);
  }

  Color _invColor(InventoryLevel l) {
    switch (l) {
      case InventoryLevel.critical: return kFigmaDanger;
      case InventoryLevel.low:      return kFigmaGold;
      case InventoryLevel.medium:   return kFigmaTerracotta;
      case InventoryLevel.full:     return kFigmaSage;
    }
  }

  String _invLabel(InventoryLevel l) {
    switch (l) {
      case InventoryLevel.critical: return 'CRITICAL';
      case InventoryLevel.low:      return 'LOW';
      case InventoryLevel.medium:   return 'MEDIUM';
      case InventoryLevel.full:     return 'FULL';
    }
  }
}

class _MiniStat extends StatelessWidget {
  final String label, value;
  const _MiniStat(this.label, this.value);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.workSans(
                fontSize: 9.sp,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).textTheme.bodySmall?.color,
                letterSpacing: 0.5,
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              value,
              style: GoogleFonts.fraunces(
                fontSize: 15.sp,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).textTheme.bodyLarge?.color,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      );
}

// ── Shopping List Summary Card ────────────────────────────────────────────────

class ShoppingSummaryCard extends StatelessWidget {
  final Async<List<KShoppingItem>> shoppingState;

  const ShoppingSummaryCard({super.key, required this.shoppingState});

  @override
  Widget build(BuildContext context) {
    if (shoppingState case AsyncData(value: final list)) {
      if (list.isEmpty) return const SizedBox.shrink();

      return Padding(
        padding: EdgeInsets.only(bottom: 20.h),
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ShoppingScreen()),
            );
          },
          borderRadius: BorderRadius.circular(20.r),
          child: FigmaCard(
            padding: EdgeInsets.all(20.w),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: kFigmaTerracotta.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.shopping_cart_outlined, color: kFigmaTerracotta, size: 28.sp),
                ),
                SizedBox(width: 16.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shopping List',
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w700,
                          color: kFigmaTerracotta,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        '${list.length} items running low',
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Theme.of(context).iconTheme.color,
                  size: 16.sp,
                ),
              ],
            ),
          ),
        ),
      );
    }
    
    return const SizedBox.shrink();
  }
}
