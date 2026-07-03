import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/kitchen_models.dart';
import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';
import '../core/utils/formatters.dart';
import '../widgets/kit.dart';
import '../widgets/charts.dart';
import '../widgets/figma_components.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class MaterialAnalysisScreen extends StatelessWidget {
  final KMaterialStock stock;
  final int sensorIndex;

  const MaterialAnalysisScreen({
    super.key,
    required this.stock,
    required this.sensorIndex,
  });

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();
    final history = store.consumptionHistory;
    final accent = figmaMaterialAccent(sensorIndex);
    
    // Find events specifically for this material
    final allActivity = store.activityAsync is AsyncData<List<KEvent>> 
        ? (store.activityAsync as AsyncData<List<KEvent>>).value 
        : <KEvent>[];
        
    final materialActivity = allActivity
        .where((e) => e.material == stock.name && e.amountGrams > 0)
        .take(10)
        .toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200.h,
            pinned: true,
            iconTheme: IconThemeData(color: Theme.of(context).iconTheme.color),
            flexibleSpace: FlexibleSpaceBar(
              title: Text(stock.name, style: TextStyle(fontWeight: FontWeight.w800, color: Theme.of(context).textTheme.bodyLarge?.color)),
              background: Container(
                color: Theme.of(context).brightness == Brightness.dark ? kFigmaCharcoalSoft : kFigmaCream2,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      right: -40.w,
                      bottom: -20.h,
                      child: Transform.rotate(
                        angle: -0.2,
                        child: Icon(
                          Icons.favorite_rounded,
                          size: 220.sp,
                          color: accent.withValues(alpha: 0.08),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.all(16.w),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (stock.weeklyLimitGrams > 0)
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: FigmaCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                LiquidBowl(
                                  fraction: stock.fillFraction,
                                  color: accent,
                                  size: 80.w,
                                ),
                                SizedBox(height: 16.h),
                                Text('Current Stock', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.bodySmall?.color)),
                                SizedBox(height: 4.h),
                                Text(formatWeight(stock.currentGrams), 
                                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22.sp, color: accent)),
                                SizedBox(height: 4.h),
                                Text('${fmtPct(stock.stockPercent)} full', style: TextStyle(fontSize: 12.sp, color: Theme.of(context).textTheme.bodySmall?.color)),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(width: 16.w),
                        Expanded(
                          child: FigmaCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                LiquidBowl(
                                  fraction: stock.healthFraction,
                                  color: stock.weeklyLimitBreached ? kFigmaDanger : kFigmaSage,
                                  size: 80.w,
                                ),
                                SizedBox(height: 16.h),
                                Text('Weekly Limit', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.bodySmall?.color)),
                                SizedBox(height: 4.h),
                                Text(
                                  '${formatWeight(stock.usedThisWeekGrams)} / ${formatWeight(stock.weeklyLimitGrams)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: stock.weeklyLimitBreached ? kFigmaDanger : kFigmaSage,
                                    fontSize: 16.sp,
                                  ),
                                ),
                                SizedBox(height: 4.h),
                                Text(
                                  stock.weeklyLimitBreached
                                      ? '⚠ Exceeded by ${formatWeight(stock.usedThisWeekGrams - stock.weeklyLimitGrams)}'
                                      : '${formatWeight(stock.weeklyLimitGrams - stock.usedThisWeekGrams)} left',
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    color: stock.weeklyLimitBreached ? kFigmaDanger : kFigmaSage,
                                    fontWeight: FontWeight.w800,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  FigmaCard(
                    padding: EdgeInsets.all(20.w),
                    child: Row(
                      children: [
                        LiquidBowl(
                          fraction: stock.fillFraction,
                          color: accent,
                          size: 90.w,
                        ),
                        SizedBox(width: 20.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.inventory_2_outlined, color: accent, size: 20.sp),
                                  SizedBox(width: 8.w),
                                  Text('Current Stock', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.bodyLarge?.color)),
                                ],
                              ),
                              SizedBox(height: 8.h),
                              Text(formatWeight(stock.currentGrams), 
                                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 28.sp, color: accent)),
                              SizedBox(height: 4.h),
                              Text('${fmtPct(stock.stockPercent)} full', style: TextStyle(fontSize: 14.sp, color: Theme.of(context).textTheme.bodySmall?.color)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                SizedBox(height: 16.h),

                StatefulBuilder(
                  builder: (context, setState) {
                    int currentPage = 0;
                    return StatefulBuilder( // Use inner StatefulBuilder to hold local state
                      builder: (context, setInnerState) {
                        return FigmaCard(
                          padding: EdgeInsets.all(16.w),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    currentPage == 0 
                                      ? 'Usage Trend' 
                                      : currentPage == 1 
                                        ? 'Weekly Health Limit' 
                                        : 'Total Consumption', 
                                    style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.bodyLarge?.color)
                                  ),
                                  Row(
                                    children: List.generate(3, (index) => Container(
                                      margin: EdgeInsets.symmetric(horizontal: 3.w),
                                      width: 6.w, height: 6.w,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: currentPage == index ? accent : Theme.of(context).dividerColor,
                                      ),
                                    )),
                                  ),
                                ],
                              ),
                              SizedBox(height: 16.h),
                              SizedBox(
                                height: 220.h,
                                child: PageView(
                                  onPageChanged: (idx) => setInnerState(() => currentPage = idx),
                                  children: [
                                    Center(
                                      child: WeightSparkLine(points: history, sensorIndex: sensorIndex, color: accent),
                                    ),
                                    HealthLimitsChart(stocks: [stock]),
                                    ConsumptionBarChart(data: [
                                      KConsumptionSummary(
                                        material: stock.name,
                                        totalConsumedGrams: stock.usedThisWeekGrams,
                                        totalRefilledGrams: 0,
                                        currentGrams: stock.currentGrams,
                                        capacityGrams: stock.capacityGrams,
                                        weeklyLimitGrams: stock.weeklyLimitGrams,
                                        limitExceeded: stock.weeklyLimitBreached,
                                      )
                                    ]),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                    );
                  }
                ),

                SizedBox(height: 16.h),

                FigmaCard(
                  padding: EdgeInsets.all(16.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Consumption Stats', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700, color: Theme.of(context).textTheme.bodyLarge?.color)),
                      SizedBox(height: 16.h),
                      Row(
                        children: [
                          _StatBox(icon: Icons.today_rounded, label: 'Today', value: formatWeight(stock.usedTodayGrams)),
                          SizedBox(width: 8.w),
                          _StatBox(icon: Icons.history_rounded, label: 'Yesterday', value: formatWeight(stock.usedYesterdayGrams)),
                          SizedBox(width: 8.w),
                          _StatBox(icon: Icons.calendar_month_rounded, label: 'This Week', value: formatWeight(stock.usedThisWeekGrams)),
                        ],
                      ),
                    ],
                  ),
                ),

                if (materialActivity.isNotEmpty) ...[
                  SizedBox(height: 16.h),
                  Text('Recent Activity', style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w800, color: Theme.of(context).textTheme.bodyLarge?.color)),
                  SizedBox(height: 8.h),
                  ...materialActivity.map((e) => Padding(
                    padding: EdgeInsets.only(bottom: 8.h),
                    child: FigmaCard(
                      padding: EdgeInsets.all(12.w),
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8.w),
                            decoration: BoxDecoration(
                              color: (e.isRefill ? kFigmaSage : accent).withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              e.isRefill ? Icons.shopping_basket : Icons.restaurant,
                              color: e.isRefill ? kFigmaSage : accent,
                              size: 20.sp,
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(e.isRefill ? 'Refilled' : 'Consumed', style: TextStyle(fontWeight: FontWeight.w600, color: Theme.of(context).textTheme.bodyLarge?.color)),
                                Text(formatTimestamp(e.happenedAt.millisecondsSinceEpoch.toString()), style: TextStyle(fontSize: 11.sp, color: Theme.of(context).textTheme.bodySmall?.color)),
                              ],
                            ),
                          ),
                          Text(
                            '${e.isRefill ? '+' : '-'}${formatWeight(e.amountGrams)}',
                            style: TextStyle(fontWeight: FontWeight.w800, color: e.isRefill ? kFigmaSage : accent, fontSize: 16.sp),
                          ),
                        ],
                      ),
                    ),
                  )),
                ],
                SizedBox(height: 40.h),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _StatBox({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 4.w),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark ? kFigmaCharcoalSoft : kFigmaCream2,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          children: [
            Icon(icon, size: 22.sp, color: kFigmaTerracotta),
            SizedBox(height: 6.h),
            Text(label, style: TextStyle(fontSize: 11.sp, color: Theme.of(context).textTheme.bodySmall?.color), overflow: TextOverflow.ellipsis),
            SizedBox(height: 4.h),
            Text(value, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16.sp, color: Theme.of(context).textTheme.bodyLarge?.color)),
          ],
        ),
      ),
    );
  }
}
