import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../widgets/pairing_widget.dart';
import '../../providers/kitchen_store.dart';
import '../../core/theme/colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/kitchen_models.dart';
import '../../widgets/kit.dart';
import '../../widgets/figma_components.dart';

import '../shopping_screen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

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
                    top: MediaQuery.of(context).padding.top + 20.h,
                    left: 24.w,
                    right: 24.w,
                    bottom: 12.h,
                  ),
                  decoration: BoxDecoration(
                    color: (isDark ? kFigmaDarkBg : kFigmaWhite).withValues(alpha: 0.7),
                    border: Border(
                      bottom: BorderSide(
                        color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.1),
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Inventory',
                        style: GoogleFonts.fraunces(
                          fontSize: 36.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                          color: Theme.of(context).textTheme.bodyLarge?.color,
                        ),
                      ),
                      SizedBox(height: 16.h),
                      TabBar(
                        controller: _tabCtrl,
                        indicatorColor: isDark ? kFigmaWhite : kFigmaCharcoal,
                        labelColor: isDark ? kFigmaWhite : kFigmaCharcoal,
                        unselectedLabelColor: Theme.of(context).textTheme.bodySmall?.color,
                        indicatorSize: TabBarIndicatorSize.label,
                        dividerColor: Colors.transparent,
                        labelStyle: GoogleFonts.workSans(
                          fontWeight: FontWeight.w700,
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

// ── Stock Levels ─────────────────────────────────────────────────────────────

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
          padding: EdgeInsets.only(top: 210.h, bottom: 100.h, left: 24.w, right: 24.w),
          itemCount: stocks.length + 1, // +1 for summary header
          separatorBuilder: (_, __) => SizedBox(height: 12.h),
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

class _InventorySummary extends StatelessWidget {
  final List<KMaterialStock> stocks;
  const _InventorySummary({required this.stocks});

  @override
  Widget build(BuildContext context) {
    final critical = stocks.where((s) => s.inventoryLevel == InventoryLevel.critical).length;
    final low      = stocks.where((s) => s.inventoryLevel == InventoryLevel.low).length;
    final ok       = stocks.where((s) => s.inventoryLevel == InventoryLevel.full || s.inventoryLevel == InventoryLevel.medium).length;

    final bgColor = critical > 0 ? kFigmaDanger : low > 0 ? kFigmaGold : kFigmaSage;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: bgColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: bgColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'INVENTORY STATUS',
                  style: GoogleFonts.workSans(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: bgColor,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  '$critical Critical, $low Low',
                  style: GoogleFonts.fraunces(
                    fontSize: 22.sp,
                    fontWeight: FontWeight.w800,
                    color: isDark ? kFigmaWhite : kFigmaCharcoal,
                    letterSpacing: -0.5,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  '$ok items adequately stocked',
                  style: GoogleFonts.workSans(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w500,
                    color: isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16.r),
              boxShadow: [
                BoxShadow(color: bgColor.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 6)),
              ],
            ),
            child: Column(
              children: [
                Text(
                  '${stocks.length}',
                  style: GoogleFonts.fraunces(
                    color: kFigmaWhite, 
                    fontWeight: FontWeight.w800, 
                    fontSize: 24.sp,
                  ),
                ),
                Text(
                  'TOTAL',
                  style: GoogleFonts.workSans(
                    color: kFigmaWhite.withValues(alpha: 0.9), 
                    fontWeight: FontWeight.w700, 
                    fontSize: 10.sp,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StockDetailCard extends StatelessWidget {
  final KMaterialStock stock;
  final KPrediction?   pred;
  final int            colorIndex;

  const _StockDetailCard(
      {required this.stock, this.pred, required this.colorIndex});

  @override
  Widget build(BuildContext context) {
    final invLevel = stock.inventoryLevel;
    final invColor = _invColor(invLevel);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return FigmaCard(
      padding: EdgeInsets.all(20.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── HEADER ──
          Row(
            children: [
              LiquidBowl(
                fraction: stock.fillFraction,
                color: invColor,
                size: 70.w,
              ),
              SizedBox(width: 16.w),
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
                              fontWeight: FontWeight.w700,
                              fontSize: 22.sp,
                              letterSpacing: -0.5,
                              color: isDark ? kFigmaWhite : kFigmaCharcoal,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        FigmaBadge(label: _invLabel(invLevel), color: invColor),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          formatWeight(stock.currentGrams, compact: true),
                          style: GoogleFonts.fraunces(
                            fontWeight: FontWeight.w800,
                            color: isDark ? kFigmaWhite : kFigmaCharcoal,
                            fontSize: 24.sp,
                            letterSpacing: -1,
                          ),
                        ),
                        Text(
                          ' / ${formatWeight(stock.capacityGrams, compact: true)} left',
                          style: GoogleFonts.workSans(
                            fontWeight: FontWeight.w600,
                            color: isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft,
                            fontSize: 14.sp,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: 20.h),

          // ── PREDICTION & INSIGHTS ──
          if (pred != null && pred!.dailyAvgGrams > 0) ...[
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: invColor.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: invColor.withValues(alpha: 0.15)),
              ),
              child: Row(
                children: [
                  Icon(Icons.auto_graph_rounded, size: 24.sp, color: invColor),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AI FORECAST',
                          style: GoogleFonts.workSans(
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w700,
                            color: invColor,
                            letterSpacing: 1.0,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          'Avg ${formatWeight(pred!.dailyAvgGrams, compact: true)}/day. Refill needed by ${shortDate(DateTime.now().add(Duration(days: pred!.daysRemaining)))}.',
                          style: GoogleFonts.workSans(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w500,
                            color: isDark ? kFigmaWhite : kFigmaCharcoal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),
          ],

          // ── STATS FOOTER & ACTION ──
          Container(
            padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 16.w),
            decoration: BoxDecoration(
              color: isDark ? kFigmaDarkElevated : kFigmaCream2,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
            ),
            child: Row(
              children: [
                _MiniStat('USED TODAY', formatWeight(stock.usedTodayGrams, compact: true)),
                _MiniStat('THIS WEEK', formatWeight(stock.usedThisWeekGrams, compact: true)),
                
                // Add to Cart Button integrated into the footer
                GestureDetector(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Added ${stock.name} to shopping list is Coming Soon....')),
                    );
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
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
                        SizedBox(width: 6.w),
                        Text(
                          'ADD',
                          style: GoogleFonts.workSans(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.sp,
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
    );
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
                fontSize: 10.sp, 
                fontWeight: FontWeight.w700, 
                color: Theme.of(context).textTheme.bodySmall?.color,
                letterSpacing: 0.5,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              value, 
              style: GoogleFonts.fraunces(
                fontSize: 16.sp, 
                fontWeight: FontWeight.w800, 
                color: Theme.of(context).textTheme.bodyLarge?.color,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      );
}

// ── Shopping List ─────────────────────────────────────────────────────────────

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
