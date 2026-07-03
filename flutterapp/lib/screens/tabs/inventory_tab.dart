import 'package:flutter/material.dart';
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

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Inventory',
            style: TextStyle(fontWeight: FontWeight.w800, color: Theme.of(context).textTheme.bodyLarge?.color)),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: kFigmaTerracotta,
          labelColor: kFigmaTerracotta,
          unselectedLabelColor: Theme.of(context).textTheme.bodySmall?.color,
          indicatorSize: TabBarIndicatorSize.label,
          tabs: const [
            Tab(text: 'Stock Levels'),
            Tab(text: 'Shopping List'),
          ],
        ),
      ),
      body: TabBarView(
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
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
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

    return FigmaCard(
      padding: EdgeInsets.all(16.w),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$critical Critical, $low Low',
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w700,
                    color: bgColor,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  '$ok materials are adequately stocked',
                  style: TextStyle(
                    fontSize: 13.sp,
                    color: Theme.of(context).textTheme.bodySmall?.color,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark ? kFigmaCharcoalSoft : kFigmaCream2,
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: Text(
              '${stocks.length}\nTotal',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).textTheme.bodyLarge?.color, 
                fontWeight: FontWeight.w700, 
                fontSize: 13.sp,
              ),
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

    return FigmaCard(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Gauge on the left
              LiquidBowl(
                fraction: stock.fillFraction,
                color: invColor,
                size: 70.w,
                child: Text(
                  fmtPct(stock.fillFraction * 100),
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w800,
                    color: kFigmaCharcoal,
                  ),
                ),
              ),
              SizedBox(width: 16.w),
              
              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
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
                            color: invColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Text(
                            _invLabel(invLevel),
                            style: TextStyle(
                              color: invColor,
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      '${formatWeight(stock.currentGrams)} / ${formatWeight(stock.capacityGrams)} remaining',
                      style: TextStyle(
                        color: Theme.of(context).textTheme.bodySmall?.color,
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: 16.h),
          Container(height: 1.h, color: Theme.of(context).dividerColor),
          SizedBox(height: 16.h),

          // Stats row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MiniStat('Used Today', formatWeight(stock.usedTodayGrams), Icons.trending_down_rounded),
              _MiniStat('This Week', formatWeight(stock.usedThisWeekGrams), Icons.calendar_today_rounded),
              if (pred != null)
                _MiniStat('Est. Left', daysLabel(pred!.daysRemaining), Icons.hourglass_bottom_rounded),
            ],
          ),

          // Prediction detail
          if (pred != null && pred!.dailyAvgGrams > 0) ...[
            SizedBox(height: 16.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark ? kFigmaCharcoalSoft : kFigmaCream2,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                children: [
                  Icon(Icons.insights_rounded, size: 16.sp, color: Theme.of(context).iconTheme.color),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      'Avg ${formatWeight(pred!.dailyAvgGrams)}/day. Next refill ~${shortDate(DateTime.now().add(Duration(days: pred!.daysRemaining)))}',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).textTheme.bodySmall?.color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          SizedBox(height: 16.h),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Added ${stock.name} to shopping list is Coming Soon....')),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).brightness == Brightness.dark ? kFigmaCharcoalSoft : kFigmaCream2,
                foregroundColor: Theme.of(context).textTheme.bodyLarge?.color,
                elevation: 0,
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  side: BorderSide(color: Theme.of(context).dividerColor),
                ),
              ),
              icon: Icon(Icons.add_shopping_cart_rounded, size: 18.sp),
              label: const Text('Add to Cart', style: TextStyle(fontWeight: FontWeight.w700)),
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
  final IconData? icon;
  const _MiniStat(this.label, this.value, [this.icon]);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 12.sp, color: Theme.of(context).textTheme.bodySmall?.color),
                  SizedBox(width: 4.w),
                  Text(label, style: TextStyle(fontSize: 10.sp, color: Theme.of(context).textTheme.bodySmall?.color)),
                ],
              ],
            ),
            SizedBox(height: 2.h),
            Text(value, style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.bodyLarge?.color)),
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
