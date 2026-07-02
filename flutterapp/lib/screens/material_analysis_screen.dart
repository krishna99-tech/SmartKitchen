import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/kitchen_models.dart';
import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';
import '../core/utils/formatters.dart';
import '../widgets/kit.dart';
import '../widgets/charts.dart';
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
    final accent = materialAccent(sensorIndex);
    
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
            flexibleSpace: FlexibleSpaceBar(
              title: Text(stock.name, style: const TextStyle(fontWeight: FontWeight.w800)),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [accent.withValues(alpha: 0.8), Theme.of(context).scaffoldBackgroundColor],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Center(
                  child: Icon(Icons.favorite_rounded, size: 80.sp, color: Colors.white.withValues(alpha: 0.3)),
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
                          child: GlassCard(
                            borderColor: accent.withValues(alpha: 0.3),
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
                                Text('Current Stock', style: Theme.of(context).textTheme.titleSmall),
                                SizedBox(height: 4.h),
                                Text(formatWeight(stock.currentGrams), 
                                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22.sp, color: accent)),
                                SizedBox(height: 4.h),
                                Text('${fmtPct(stock.stockPercent)} full', style: Theme.of(context).textTheme.bodySmall),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(width: 16.w),
                        Expanded(
                          child: GlassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                LiquidBowl(
                                  fraction: stock.healthFraction,
                                  color: stock.weeklyLimitBreached ? kHealthExceeded : kHealthGood,
                                  size: 80.w,
                                ),
                                SizedBox(height: 16.h),
                                Text('Weekly Limit', style: Theme.of(context).textTheme.titleSmall),
                                SizedBox(height: 4.h),
                                Text(
                                  '${formatWeight(stock.usedThisWeekGrams)} / ${formatWeight(stock.weeklyLimitGrams)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: stock.weeklyLimitBreached ? kHealthExceeded : kHealthGood,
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
                                    color: stock.weeklyLimitBreached ? kHealthExceeded : kHealthGood,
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
                  GlassCard(
                    borderColor: accent.withValues(alpha: 0.3),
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
                                  Text('Current Stock', style: Theme.of(context).textTheme.titleMedium),
                                ],
                              ),
                              SizedBox(height: 8.h),
                              Text(formatWeight(stock.currentGrams), 
                                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 28.sp, color: accent)),
                              SizedBox(height: 4.h),
                              Text('${fmtPct(stock.stockPercent)} full', style: Theme.of(context).textTheme.bodyMedium),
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
                        return GlassCard(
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
                                    style: Theme.of(context).textTheme.titleMedium
                                  ),
                                  Row(
                                    children: List.generate(3, (index) => Container(
                                      margin: EdgeInsets.symmetric(horizontal: 3.w),
                                      width: 6.w, height: 6.w,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: currentPage == index ? accent : Colors.grey.withValues(alpha: 0.3),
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

                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Consumption Stats', style: Theme.of(context).textTheme.titleMedium),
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
                  Text('Recent Activity', style: Theme.of(context).textTheme.titleLarge),
                  SizedBox(height: 8.h),
                  ...materialActivity.map((e) => Padding(
                    padding: EdgeInsets.only(bottom: 8.h),
                    child: GlassCard(
                      padding: EdgeInsets.all(12.w),
                      child: Row(
                        children: [
                          Icon(
                            e.isRefill ? Icons.shopping_basket : Icons.restaurant,
                            color: e.isRefill ? kNeonGreen : accent,
                            size: 24.sp,
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(e.isRefill ? 'Refilled' : 'Consumed', style: const TextStyle(fontWeight: FontWeight.w600)),
                                Text(formatTimestamp(e.happenedAt.millisecondsSinceEpoch.toString()), style: Theme.of(context).textTheme.bodySmall),
                              ],
                            ),
                          ),
                          Text(
                            '${e.isRefill ? '+' : '-'}${formatWeight(e.amountGrams)}',
                            style: TextStyle(fontWeight: FontWeight.w800, color: e.isRefill ? kNeonGreen : accent),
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
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Column(
          children: [
            Icon(icon, size: 22.sp, color: Theme.of(context).colorScheme.primary),
            SizedBox(height: 6.h),
            Text(label, style: Theme.of(context).textTheme.bodySmall, overflow: TextOverflow.ellipsis),
            SizedBox(height: 4.h),
            Text(value, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16.sp)),
          ],
        ),
      ),
    );
  }
}
