import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/kitchen_models.dart';
import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';
import '../core/utils/formatters.dart';
import '../widgets/kit.dart';
import '../widgets/charts.dart';
import '../widgets/kitchen_widgets.dart'; // For EventTile
import 'package:flutter_screenutil/flutter_screenutil.dart';

class MaterialAnalysisScreen extends StatefulWidget {
  final KMaterialStock initialStock;
  final int sensorIndex;

  const MaterialAnalysisScreen({
    super.key,
    required this.initialStock,
    required this.sensorIndex,
  });

  @override
  State<MaterialAnalysisScreen> createState() => _MaterialAnalysisScreenState();
}

class _MaterialAnalysisScreenState extends State<MaterialAnalysisScreen> {
  int _activeTabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();
    final history = store.consumptionHistory;
    final accent = figmaMaterialAccent(widget.sensorIndex);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Dynamically fetch latest stock to reflect limit updates instantly
    final stock = store.inventoryAsync is AsyncData<List<KMaterialStock>> 
        ? (store.inventoryAsync as AsyncData<List<KMaterialStock>>).value.firstWhere(
            (s) => s.name == widget.initialStock.name, 
            orElse: () => widget.initialStock
          )
        : widget.initialStock;
        
    // Calculate the alphabetical index of the material for the backend history array
    int chartDataIndex = widget.sensorIndex;
    if (store.inventoryAsync case AsyncData(value: final invList)) {
      final sortedList = List<KMaterialStock>.from(invList)..sort((a, b) => a.name.compareTo(b.name));
      chartDataIndex = sortedList.indexWhere((s) => s.name == widget.initialStock.name);
      if (chartDataIndex == -1) chartDataIndex = widget.sensorIndex;
    }
    
    // Find events specifically for this material
    final allActivity = store.activityAsync is AsyncData<List<KEvent>> 
        ? (store.activityAsync as AsyncData<List<KEvent>>).value 
        : <KEvent>[];
        
    final materialActivity = allActivity
        .where((e) => e.material == stock.name && e.amountGrams > 0)
        .take(10)
        .toList();

    return Scaffold(
      backgroundColor: isDark ? kFigmaDarkBg : kFigmaWhite,
      // 1. Sticky Action Bar
      bottomNavigationBar: Container(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h).copyWith(
          bottom: 14.h + MediaQuery.of(context).padding.bottom,
        ),
        decoration: BoxDecoration(
          color: isDark ? kFigmaDarkElevated : kFigmaWhite,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.06),
              blurRadius: 20,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: Row(
          children: [
            // Exact stock weight display
            Expanded(
              flex: 2,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current Stock',
                    style: GoogleFonts.workSans(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                      color: isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft,
                    ),
                  ),
                  Text(
                    formatWeight(stock.currentGrams),
                    style: GoogleFonts.fraunces(
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w800,
                      color: isDark ? kFigmaWhite : kFigmaCharcoal,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
            ),
            // CTA Button
            Expanded(
              flex: 3,
              child: GestureDetector(
                onTap: () => _showManageStockSheet(context, store, accent, isDark, stock),
                child: Container(
                  height: 50.h,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(16.r),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.3),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.tune_rounded, size: 18.sp, color: kFigmaWhite),
                      SizedBox(width: 8.w),
                      Text(
                        'MANAGE GOAL & STOCK',
                        style: GoogleFonts.workSans(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: kFigmaWhite,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      body: CustomScrollView(
        slivers: [
          // 2. Sticky Collapsible Hero Gradient Header
          SliverAppBar(
            pinned: true,
            expandedHeight: 290.h,
            backgroundColor: isDark ? kFigmaDarkBg : kFigmaWhite,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            leading: UnconstrainedBox(
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 36.w,
                  height: 36.w,
                  decoration: BoxDecoration(
                    color: isDark ? kFigmaDarkCard : kFigmaWhite,
                    shape: BoxShape.circle,
                    border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Icon(Icons.arrow_back_rounded, size: 18.sp, color: isDark ? kFigmaWhite : kFigmaCharcoal),
                ),
              ),
            ),
            title: Text(
              stock.name,
              style: GoogleFonts.fraunces(
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
                color: isDark ? kFigmaWhite : kFigmaCharcoal,
                letterSpacing: -0.5,
              ),
            ),
            centerTitle: true,
            actions: [
              UnconstrainedBox(
                child: GestureDetector(
                  onTap: () => showAboutMaterialSheet(context, stock, accent, isDark, widget.sensorIndex),
                  child: Container(
                    width: 36.w,
                    height: 36.w,
                    decoration: BoxDecoration(
                      color: isDark ? kFigmaDarkCard : kFigmaWhite,
                      shape: BoxShape.circle,
                      border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
                    ),
                    child: Icon(Icons.info_outline_rounded, size: 18.sp, color: accent),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              UnconstrainedBox(
                child: GestureDetector(
                  onTap: () => _showManageStockSheet(context, store, accent, isDark, stock),
                  child: Container(
                    width: 36.w,
                    height: 36.w,
                    decoration: BoxDecoration(
                      color: isDark ? kFigmaDarkCard : kFigmaWhite,
                      shape: BoxShape.circle,
                      border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
                    ),
                    child: Icon(Icons.tune_rounded, size: 18.sp, color: accent),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              UnconstrainedBox(
                child: GestureDetector(
                  onTap: () => _showQuickTareDialog(store, stock, isDark),
                  child: Container(
                    width: 36.w,
                    height: 36.w,
                    decoration: BoxDecoration(
                      color: isDark ? kFigmaDarkCard : kFigmaWhite,
                      shape: BoxShape.circle,
                      border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
                    ),
                    child: Icon(Icons.exposure_zero_rounded, size: 18.sp, color: accent),
                  ),
                ),
              ),
              SizedBox(width: 14.w),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      accent.withValues(alpha: isDark ? 0.28 : 0.14),
                      isDark ? kFigmaDarkBg : kFigmaWhite,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(32.r),
                    bottomRight: Radius.circular(32.r),
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: EdgeInsets.only(top: 44.h, left: 20.w, right: 20.w),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Hero Icon Container
                        Container(
                          width: 80.w,
                          height: 80.w,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                            border: Border.all(color: accent.withValues(alpha: 0.3), width: 2.w),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: 0.2),
                                blurRadius: 30,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Icon(
                              getMaterialIcon(stock.name),
                              size: 40.sp,
                              color: accent,
                            ),
                          ),
                        ),
                        SizedBox(height: 12.h),

                        // Title & Slot Pill
                        Text(
                          stock.name,
                          style: GoogleFonts.fraunces(
                            fontSize: 26.sp,
                            fontWeight: FontWeight.w800,
                            color: isDark ? kFigmaWhite : kFigmaCharcoal,
                            letterSpacing: -0.5,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                              decoration: BoxDecoration(
                                color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Text(
                                'Sensor Slot #${widget.sensorIndex + 1}',
                                style: GoogleFonts.workSans(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                                ),
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Text(
                                fmtPct(stock.stockPercent),
                                style: GoogleFonts.workSans(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.sp,
                                  color: accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 10.h),

                        // Quick Badges Row
                        Wrap(
                          spacing: 8.w,
                          runSpacing: 8.h,
                          alignment: WrapAlignment.center,
                          children: [
                            if (stock.weeklyLimitBreached)
                              _buildQuickBadge('Limit Exceeded', kFigmaDanger, isDark),
                            if (stock.stockPercent < 0.2)
                              _buildQuickBadge('Low Stock', kFigmaGold, isDark)
                            else
                              _buildQuickBadge('Healthy', kFigmaSage, isDark),
                            if (materialActivity.isNotEmpty)
                              _buildQuickBadge('Active Today', accent, isDark),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 3. Page Content Body
          SliverToBoxAdapter(
            child: Column(
              children: [
                SizedBox(height: 16.h),

            // 3. Quick Metrics Micro-Grid (4 Stat Chips)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Row(
                children: [
                  _buildStatCard('CURRENT', formatWeight(stock.currentGrams), accent, isDark),
                  SizedBox(width: 8.w),
                  _buildStatCard('CAPACITY', formatWeight(stock.capacityGrams), isDark ? kFigmaWhite : kFigmaCharcoal, isDark),
                  SizedBox(width: 8.w),
                  _buildStatCard('WEEKLY USED', formatWeight(stock.usedThisWeekGrams), accent, isDark),
                  SizedBox(width: 8.w),
                  _buildStatCard('WEEKLY GOAL', stock.weeklyLimitGrams > 0 ? formatWeight(stock.weeklyLimitGrams) : 'None', kFigmaSage, isDark),
                ],
              ),
            ),
            SizedBox(height: 20.h),

            // 4. Glassmorphic Weekly Target Goal Card
            if (stock.weeklyLimitGrams > 0) ...[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: Container(
                  padding: EdgeInsets.all(18.w),
                  decoration: BoxDecoration(
                    color: isDark ? kFigmaDarkCard : kFigmaWhite,
                    borderRadius: BorderRadius.circular(24.r),
                    border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
                    boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 16)],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          LiquidBowl(
                            fraction: stock.healthFraction.clamp(0.0, 1.0),
                            color: stock.weeklyLimitBreached ? kFigmaDanger : kFigmaSage,
                            size: 64.w,
                          ),
                          SizedBox(width: 18.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'WEEKLY INTAKE TARGET',
                                  style: GoogleFonts.workSans(
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w700,
                                    color: stock.weeklyLimitBreached ? kFigmaDanger : kFigmaSage,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                SizedBox(height: 4.h),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      formatWeight(stock.usedThisWeekGrams, compact: true),
                                      style: GoogleFonts.fraunces(
                                        fontSize: 24.sp,
                                        fontWeight: FontWeight.w800,
                                        color: stock.weeklyLimitBreached ? kFigmaDanger : (isDark ? kFigmaWhite : kFigmaCharcoal),
                                      ),
                                    ),
                                    Text(
                                      ' / ${formatWeight(stock.weeklyLimitGrams, compact: true)}',
                                      style: GoogleFonts.workSans(
                                        fontSize: 13.sp,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 14.h),
                      // Alert status chip
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                        decoration: BoxDecoration(
                          color: (stock.weeklyLimitBreached ? kFigmaDanger : kFigmaSage).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              stock.weeklyLimitBreached ? Icons.warning_amber_rounded : Icons.check_circle_outline_rounded,
                              size: 15.sp,
                              color: stock.weeklyLimitBreached ? kFigmaDanger : kFigmaSage,
                            ),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Text(
                                stock.weeklyLimitBreached
                                    ? 'Exceeded weekly limit by ${formatWeight(stock.usedThisWeekGrams - stock.weeklyLimitGrams, compact: true)}!'
                                    : 'On track! ${formatWeight(stock.weeklyLimitGrams - stock.usedThisWeekGrams, compact: true)} left.',
                                style: GoogleFonts.workSans(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w700,
                                  color: stock.weeklyLimitBreached ? kFigmaDanger : kFigmaSage,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20.h),
            ],

            // 5. Interactive Segmented Tab Analytics Studio
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Container(
                padding: EdgeInsets.all(18.w),
                decoration: BoxDecoration(
                  color: isDark ? kFigmaDarkCard : kFigmaWhite,
                  borderRadius: BorderRadius.circular(24.r),
                  border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Segmented Tab Switcher
                    Container(
                      padding: EdgeInsets.all(4.w),
                      decoration: BoxDecoration(
                        color: isDark ? kFigmaDarkElevated : kFigmaCream2,
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      child: Row(
                        children: [
                          _buildTabButton(0, 'Usage Trend', accent, isDark),
                          _buildTabButton(1, 'Weekly Health', accent, isDark),
                          _buildTabButton(2, 'Consumption', accent, isDark),
                        ],
                      ),
                    ),
                    SizedBox(height: 20.h),

                    // Active Chart View
                    SizedBox(
                      height: 210.h,
                      child: IndexedStack(
                        index: _activeTabIndex,
                        children: [
                          Center(
                            child: WeightSparkLine(points: history, sensorIndex: chartDataIndex, color: accent),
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
              ),
            ),
            SizedBox(height: 20.h),

             // 6. Recent Activity Timeline Section
            if (materialActivity.isNotEmpty) ...[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: Container(
                  padding: EdgeInsets.all(18.w),
                  decoration: BoxDecoration(
                    color: isDark ? kFigmaDarkCard : kFigmaWhite,
                    borderRadius: BorderRadius.circular(24.r),
                    border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Recent Activity Log', 
                        style: GoogleFonts.workSans(
                          fontSize: 16.sp, 
                          fontWeight: FontWeight.w800, 
                          color: isDark ? kFigmaWhite : kFigmaCharcoal,
                        ),
                      ),
                      SizedBox(height: 14.h),
                      ...materialActivity.map((e) => EventTile(event: e)),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20.h),
            ],

            // 7. About & Storage Insights Card
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Container(
                padding: EdgeInsets.all(18.w),
                decoration: BoxDecoration(
                  color: isDark ? kFigmaDarkCard : kFigmaWhite,
                  borderRadius: BorderRadius.circular(24.r),
                  border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.menu_book_rounded, size: 18.sp, color: accent),
                            SizedBox(width: 8.w),
                            Text(
                              'About ${stock.name}', 
                              style: GoogleFonts.workSans(
                                fontSize: 15.sp, 
                                fontWeight: FontWeight.w800, 
                                color: isDark ? kFigmaWhite : kFigmaCharcoal,
                              ),
                            ),
                          ],
                        ),
                        GestureDetector(
                          onTap: () => showAboutMaterialSheet(context, stock, accent, isDark, widget.sensorIndex),
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: Text(
                              'FULL GUIDE',
                              style: GoogleFonts.workSans(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w800,
                                color: accent,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      getMaterialKnowledge(stock.name)['overview'] ?? 
                          '${stock.name} is tracked live via high-precision load cells to prevent over-consumption and automate restock alerts.',
                      style: GoogleFonts.workSans(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w500,
                        color: isDark ? kFigmaCream2.withValues(alpha: 0.7) : kFigmaCharcoalSoft,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Extra padding at bottom to scroll past sticky action bar
            SizedBox(height: 100.h),
          ],
        ),
      ),
    ],
  ),
);
}

  Widget _buildTabButton(int index, String label, Color accent, bool isDark) {
    final isActive = _activeTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _activeTabIndex = index;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.symmetric(vertical: 8.h),
          decoration: BoxDecoration(
            color: isActive ? (isDark ? kFigmaDarkCard : kFigmaWhite) : Colors.transparent,
            borderRadius: BorderRadius.circular(12.r),
            boxShadow: isActive
                ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6)]
                : [],
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.workSans(
                fontSize: 11.sp,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                color: isActive ? accent : (isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color, bool isDark) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 8.w),
        decoration: BoxDecoration(
          color: isDark ? kFigmaDarkCard : kFigmaCream2,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: GoogleFonts.workSans(
                fontSize: 8.sp,
                fontWeight: FontWeight.w700,
                color: isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft,
                letterSpacing: 0.4,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 4.h),
            Text(
              value,
              style: GoogleFonts.fraunces(
                fontSize: 13.sp,
                fontWeight: FontWeight.w800,
                color: color,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickBadge(String text, Color color, bool isDark) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6.r),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.workSans(
          fontSize: 10.sp,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Future<void> _showQuickTareDialog(KitchenStore store, KMaterialStock stock, bool isDark) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? kFigmaDarkCard : kFigmaWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
        title: Text(
          'Zero Scale / Tare',
          style: GoogleFonts.fraunces(fontWeight: FontWeight.w700, fontSize: 18.sp, color: isDark ? kFigmaWhite : kFigmaCharcoal),
        ),
        content: Text(
          'Ensure the container for ${stock.name} is empty on Slot #${widget.sensorIndex + 1}, then confirm to zero out this scale.',
          style: GoogleFonts.workSans(fontSize: 14.sp, color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('CANCEL', style: GoogleFonts.workSans(fontWeight: FontWeight.w600, color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kFigmaTerracotta,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('TARE NOW', style: GoogleFonts.workSans(fontWeight: FontWeight.w700, color: kFigmaWhite)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final slotId = 'd${widget.sensorIndex}';
      await store.tareDevice(store.activeDeviceId, slotId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tare command sent for ${stock.name}!'),
          backgroundColor: kFigmaSage,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
        ),
      );
    }
  }

  void _showManageStockSheet(BuildContext context, KitchenStore store, Color accent, bool isDark, KMaterialStock stock) {
    showManageStockSheet(context, store, accent, isDark, stock);
  }
}

void showManageStockSheet(BuildContext context, KitchenStore store, Color accent, bool isDark, KMaterialStock stock) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ManageStockSheet(
      stock: stock,
      store: store,
      accent: accent,
    ),
  );
}

IconData getMaterialIcon(String name) {
  final lower = name.toLowerCase();
  if (lower.contains('salt')) return Icons.grain_rounded;
  if (lower.contains('sugar')) return Icons.cookie_outlined;
  if (lower.contains('oil')) return Icons.water_drop_rounded;
  if (lower.contains('rice') || lower.contains('wheat') || lower.contains('flour')) return Icons.grass_rounded;
  if (lower.contains('tea') || lower.contains('coffee')) return Icons.local_cafe_rounded;
  return Icons.monitor_heart_rounded;
}

void showAboutMaterialSheet(BuildContext context, KMaterialStock stock, Color accent, bool isDark, int sensorIndex) {
    final infoMap = getMaterialKnowledge(stock.name);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, MediaQuery.of(context).padding.bottom + 24.h),
        decoration: BoxDecoration(
          color: isDark ? kFigmaDarkElevated : kFigmaWhite,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
          border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag indicator handle
            Center(
              child: Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: (isDark ? kFigmaCream2 : kFigmaCharcoal).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
            SizedBox(height: 20.h),

            // Header Title
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(getMaterialIcon(stock.name), color: accent, size: 24.sp),
                ),
                SizedBox(width: 14.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'About ${stock.name}',
                        style: GoogleFonts.fraunces(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w800,
                          color: isDark ? kFigmaWhite : kFigmaCharcoal,
                        ),
                      ),
                      Text(
                        'Smart Kitchen Container Slot #${sensorIndex + 1}',
                        style: GoogleFonts.workSans(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 20.h),

            // 1. Overview Block
            buildAboutInfoBlock(
              title: 'Overview & Kitchen Role',
              icon: Icons.auto_awesome_rounded,
              content: infoMap['overview'] ?? '${stock.name} is tracked live via load-cell weight sensors to log consumption and generate restock alerts.',
              accent: accent,
              isDark: isDark,
            ),
            SizedBox(height: 12.h),

            // 2. Health & Guidelines Block
            buildAboutInfoBlock(
              title: 'Health & Intake Guidance',
              icon: Icons.health_and_safety_outlined,
              content: infoMap['health'] ?? 'Weekly limit is set to ${formatWeight(stock.weeklyLimitGrams)} to balance consumption.',
              accent: stock.weeklyLimitBreached ? kFigmaDanger : kFigmaSage,
              isDark: isDark,
            ),
            SizedBox(height: 12.h),

            // 3. Hardware & Sensor Block
            buildAboutInfoBlock(
              title: 'Hardware & Load-Cell Sensor',
              icon: Icons.sensors_rounded,
              content: 'Assigned to Sensor Slot #${sensorIndex + 1}. Max container capacity is ${formatWeight(stock.capacityGrams)}. Auto low-stock alert triggers at 20%.',
              accent: kFigmaSage,
              isDark: isDark,
            ),
            SizedBox(height: 24.h),

            // Dismiss Button
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: double.infinity,
                height: 50.h,
                decoration: BoxDecoration(
                  color: isDark ? kFigmaDarkCard : kFigmaCream2,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
                ),
                child: Center(
                  child: Text(
                    'CLOSE GUIDE',
                    style: GoogleFonts.workSans(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: isDark ? kFigmaWhite : kFigmaCharcoal,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

Widget buildAboutInfoBlock({
    required String title,
    required IconData icon,
    required String content,
    required Color accent,
    required bool isDark,
  }) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: isDark ? kFigmaDarkCard : kFigmaCream2,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16.sp, color: accent),
              SizedBox(width: 8.w),
              Text(
                title,
                style: GoogleFonts.workSans(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            content,
            style: GoogleFonts.workSans(
              fontSize: 12.sp,
              fontWeight: FontWeight.w500,
              color: isDark ? kFigmaWhite.withValues(alpha: 0.85) : kFigmaCharcoal,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

Map<String, String> getMaterialKnowledge(String materialName) {
    final name = materialName.toLowerCase();
    if (name.contains('sugar')) {
      return {
        'overview': 'Sugar adds sweetness to daily meals and beverages. Smart Kitchen monitors intake to prevent hidden sugar over-consumption.',
        'health': 'The World Health Organization (WHO) recommends limiting added sugar to under 25g daily (approx. 175g per week).',
      };
    } else if (name.contains('salt')) {
      return {
        'overview': 'Salt provides essential sodium chloride. Precise load-cell tracking helps maintain balanced sodium levels.',
        'health': 'Recommended daily sodium intake is under 5g of salt (approx. 35g per week) to maintain cardiovascular health.',
      };
    } else if (name.contains('coffee')) {
      return {
        'overview': 'Coffee beans or ground coffee provide natural caffeine. Smart containers preserve bean aroma and freshness.',
        'health': 'Moderate caffeine consumption is up to 400mg daily (approx. 250g-300g grounds per week).',
      };
    } else if (name.contains('tea')) {
      return {
        'overview': 'Tea leaves offer rich antioxidants and natural refreshment. Container sealed storage prevents moisture absorption.',
        'health': 'Drinking 2-4 cups of tea daily (approx. 100g-150g weekly) supports metabolism and focus.',
      };
    } else if (name.contains('flour') || name.contains('atta')) {
      return {
        'overview': 'Flour is a essential staple for cooking and baking. Automated inventory tracking ensures seamless meal prep.',
        'health': 'Store in a dry container. Consumption guidelines depend on household dietary requirements.',
      };
    } else if (name.contains('rice')) {
      return {
        'overview': 'Rice is a primary carbohydrate grain. Load cell sensors forecast remaining days of supply and reorder dates.',
        'health': 'Standard single serving is 50g-75g dry weight.',
      };
    }
    return {
      'overview': '$materialName is monitored in real-time by your Smart Kitchen scale module to log daily usage and issue low-stock alerts.',
      'health': 'Set a weekly limit to keep your pantry inventory balanced and track dietary usage.',
    };
  }

class _ManageStockSheet extends StatefulWidget {
  final KMaterialStock stock;
  final KitchenStore store;
  final Color accent;

  const _ManageStockSheet({
    required this.stock,
    required this.store,
    required this.accent,
  });

  @override
  State<_ManageStockSheet> createState() => _ManageStockSheetState();
}

class _ManageStockSheetState extends State<_ManageStockSheet> {
  late double _limitValue;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _limitValue = widget.stock.weeklyLimitGrams;
    if (_limitValue == 0) _limitValue = 1000; // Default if unset
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.only(
        top: 24.h,
        left: 24.w,
        right: 24.w,
        bottom: 24.h + MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: isDark ? kFigmaDarkBg : kFigmaWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Manage ${widget.stock.name}',
                style: GoogleFonts.fraunces(
                  fontSize: 24.sp,
                  fontWeight: FontWeight.w800,
                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                  letterSpacing: -0.5,
                ),
              ),
              IconButton(
                icon: Icon(Icons.close_rounded, color: isDark ? kFigmaWhite : kFigmaCharcoal),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          SizedBox(height: 24.h),
          
          Text(
            'WEEKLY HEALTH LIMIT',
            style: GoogleFonts.workSans(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: widget.accent,
              letterSpacing: 1.0,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Set the maximum amount of ${widget.stock.name} you want to consume per week. KitchenOS will warn you if you exceed it.',
            style: GoogleFonts.workSans(
              fontSize: 14.sp,
              color: isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft,
            ),
          ),
          SizedBox(height: 32.h),

          Center(
            child: Text(
              formatWeight(_limitValue),
              style: GoogleFonts.fraunces(
                fontSize: 42.sp,
                fontWeight: FontWeight.w800,
                color: isDark ? kFigmaWhite : kFigmaCharcoal,
                letterSpacing: -1,
              ),
            ),
          ),
          SizedBox(height: 16.h),

          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: widget.accent,
              inactiveTrackColor: widget.accent.withValues(alpha: 0.1),
              thumbColor: widget.accent,
              overlayColor: widget.accent.withValues(alpha: 0.2),
              trackHeight: 8.h,
              thumbShape: RoundSliderThumbShape(enabledThumbRadius: 12.r),
            ),
            child: Slider(
              value: _limitValue,
              min: 0,
              max: widget.stock.capacityGrams > 0 ? widget.stock.capacityGrams * 2 : 5000,
              divisions: 100,
              onChanged: (val) {
                setState(() {
                  _limitValue = val;
                });
              },
            ),
          ),
          SizedBox(height: 32.h),

          GestureDetector(
            onTap: _isSaving ? null : () async {
              setState(() => _isSaving = true);
              try {
                await widget.store.updateWeeklyLimit(widget.stock.name, _limitValue);
                if (!context.mounted) return;
                Navigator.pop(context);
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Failed to update limit')),
                );
              } finally {
                if (mounted) setState(() => _isSaving = false);
              }
            },
            child: Container(
              height: 56.h,
              decoration: BoxDecoration(
                color: widget.accent,
                borderRadius: BorderRadius.circular(16.r),
                boxShadow: [
                  BoxShadow(
                    color: widget.accent.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: _isSaving 
                  ? SizedBox(height: 24.h, width: 24.h, child: const CircularProgressIndicator(color: kFigmaWhite, strokeWidth: 2))
                  : Text(
                      'SAVE LIMIT',
                      style: GoogleFonts.workSans(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                        color: kFigmaWhite,
                        letterSpacing: 0.5,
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
