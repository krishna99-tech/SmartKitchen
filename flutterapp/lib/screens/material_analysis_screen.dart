import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/kitchen_models.dart';
import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';
import '../core/utils/formatters.dart';
import '../widgets/kit.dart';
import '../widgets/charts.dart';
import '../widgets/figma_components.dart';
import '../widgets/kitchen_widgets.dart'; // For EventTile
import 'package:flutter_screenutil/flutter_screenutil.dart';

class MaterialAnalysisScreen extends StatelessWidget {
  final KMaterialStock initialStock;
  final int sensorIndex;

  const MaterialAnalysisScreen({
    super.key,
    required this.initialStock,
    required this.sensorIndex,
  });

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();
    final history = store.consumptionHistory;
    final accent = figmaMaterialAccent(sensorIndex);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Dynamically fetch latest stock to reflect limit updates instantly
    final stock = store.inventoryAsync is AsyncData<List<KMaterialStock>> 
        ? (store.inventoryAsync as AsyncData<List<KMaterialStock>>).value.firstWhere((s) => s.name == initialStock.name, orElse: () => initialStock)
        : initialStock;
        
    // Calculate the alphabetical index of the material for the backend history array
    int chartDataIndex = sensorIndex;
    if (store.inventoryAsync case AsyncData(value: final invList)) {
      final sortedList = List<KMaterialStock>.from(invList)..sort((a, b) => a.name.compareTo(b.name));
      chartDataIndex = sortedList.indexWhere((s) => s.name == initialStock.name);
      if (chartDataIndex == -1) chartDataIndex = sensorIndex;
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
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h).copyWith(
          bottom: 12.h + MediaQuery.of(context).padding.bottom,
        ),
        decoration: BoxDecoration(
          color: isDark ? kFigmaDarkElevated : kFigmaWhite,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
              blurRadius: 20,
              offset: const Offset(0, -5),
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
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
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
            // Huge CTA Button
            Expanded(
              flex: 3,
              child: GestureDetector(
                onTap: () => _showManageStockSheet(context, store, accent, isDark, stock),
                child: Container(
                  height: 52.h,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(16.r),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      'MANAGE STOCK',
                      style: GoogleFonts.workSans(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w700,
                        color: kFigmaWhite,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 2. Product Photography Header
            Container(
              width: double.infinity,
              height: 340.h, // Massive height
              decoration: BoxDecoration(
                color: isDark ? kFigmaDarkCard : kFigmaCream2,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30.r),
                  bottomRight: Radius.circular(30.r),
                ),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Transform.rotate(
                      angle: -0.1,
                      child: Container(
                        padding: EdgeInsets.all(40.w),
                        decoration: BoxDecoration(
                          color: isDark ? kFigmaDarkElevated : kFigmaWhite,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.1),
                              blurRadius: 40,
                              spreadRadius: 10,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.inventory_2_rounded,
                          size: 120.sp,
                          color: accent,
                        ),
                      ),
                    ),
                  ),
                  // Custom Back Button
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 10.h,
                    left: 16.w,
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: EdgeInsets.all(10.w),
                        decoration: BoxDecoration(
                          color: isDark ? kFigmaDarkElevated : kFigmaWhite,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: Icon(Icons.arrow_back_rounded, size: 24.sp, color: isDark ? kFigmaWhite : kFigmaCharcoal),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 3. Full-Width Content Bands
            _buildBlinkitBand(
              isDark: isDark,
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
                            fontSize: 32.sp,
                            fontWeight: FontWeight.w800,
                            color: isDark ? kFigmaWhite : kFigmaCharcoal,
                            letterSpacing: -1,
                          ),
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.bolt_rounded, size: 14.sp, color: accent),
                            SizedBox(width: 4.w),
                            Text(
                              '${fmtPct(stock.stockPercent)}',
                              style: GoogleFonts.workSans(
                                fontWeight: FontWeight.w800,
                                fontSize: 13.sp,
                                color: accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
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
            
            _buildDivider(isDark),

            // Health Limit Row (like Nutrition Facts)
            if (stock.weeklyLimitGrams > 0) ...[
              _buildBlinkitBand(
                isDark: isDark,
                child: Row(
                  children: [
                    LiquidBowl(
                      fraction: stock.healthFraction,
                      color: stock.weeklyLimitBreached ? kFigmaDanger : kFigmaSage,
                      size: 60.w,
                    ),
                    SizedBox(width: 20.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Weekly Limit',
                            style: GoogleFonts.workSans(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
                              color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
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
                                  fontSize: 22.sp,
                                  fontWeight: FontWeight.w800,
                                  color: stock.weeklyLimitBreached ? kFigmaDanger : (isDark ? kFigmaWhite : kFigmaCharcoal),
                                ),
                              ),
                              Text(
                                ' / ${formatWeight(stock.weeklyLimitGrams, compact: true)}',
                                style: GoogleFonts.workSans(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white30 : Colors.black38,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _buildDivider(isDark),
            ],

            // Swipeable Charts
            _buildBlinkitBand(
              isDark: isDark,
              child: StatefulBuilder(
                builder: (context, setInnerState) {
                  int currentPage = 0;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            currentPage == 0 
                              ? 'Usage Trend' 
                              : currentPage == 1 
                                ? 'Weekly Health' 
                                : 'Consumption', 
                            style: GoogleFonts.workSans(
                              fontSize: 16.sp, 
                              fontWeight: FontWeight.w700, 
                              color: isDark ? kFigmaWhite : kFigmaCharcoal
                            ),
                          ),
                          Row(
                            children: List.generate(3, (index) => Container(
                              margin: EdgeInsets.symmetric(horizontal: 3.w),
                              width: 6.w, height: 6.w,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: currentPage == index ? accent : (isDark ? Colors.white24 : Colors.black12),
                              ),
                            )),
                          ),
                        ],
                      ),
                      SizedBox(height: 20.h),
                      SizedBox(
                        height: 220.h,
                        child: PageView(
                          onPageChanged: (idx) => setInnerState(() => currentPage = idx),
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
                  );
                }
              ),
            ),
            
            _buildDivider(isDark),

            // Recent Activity (using the new Timeline layout)
            if (materialActivity.isNotEmpty)
              _buildBlinkitBand(
                isDark: isDark,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recent Activity', 
                      style: GoogleFonts.workSans(
                        fontSize: 18.sp, 
                        fontWeight: FontWeight.w800, 
                        color: isDark ? kFigmaWhite : kFigmaCharcoal
                      ),
                    ),
                    SizedBox(height: 16.h),
                    ...materialActivity.map((e) => EventTile(event: e)),
                  ],
                ),
              ),
            
            // Extra padding at bottom to scroll past sticky action bar
            SizedBox(height: 80.h),
          ],
        ),
      ),
    );
  }

  Widget _buildBlinkitBand({required Widget child, required bool isDark}) {
    return Container(
      width: double.infinity,
      color: isDark ? kFigmaDarkBg : kFigmaWhite,
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
      child: child,
    );
  }

  Widget _buildDivider(bool isDark) {
    return Container(
      height: 8.h,
      color: isDark ? kFigmaDarkCard : kFigmaCream2.withValues(alpha: 0.5),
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

  void _showManageStockSheet(BuildContext context, KitchenStore store, Color accent, bool isDark, KMaterialStock stock) {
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
                if (mounted) Navigator.pop(context);
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to update limit')),
                  );
                }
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
                  ? SizedBox(height: 24.h, width: 24.h, child: CircularProgressIndicator(color: kFigmaWhite, strokeWidth: 2))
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
