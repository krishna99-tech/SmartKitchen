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

// ── Stock Levels View (Visual Pantry Shelves) ──────────────────────────────────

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
      AsyncData(value: final stocks) => _buildPantryShelvesLayout(context, stocks),
      AsyncError(message: final msg) => EmptyState(
          icon: Icons.error_outline,
          title: 'Failed to load inventory',
          subtitle: msg,
          onAction: store.refreshAll,
        ),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _buildPantryShelvesLayout(BuildContext context, List<KMaterialStock> stocks) {
    final List<Widget> shelfWidgets = [];

    // The predefined UI styles for shelves in sequence.
    final shelfMeta = [
      (title: 'TOP SHELF • SPICES & BEVERAGES', icon: Icons.coffee_rounded, color: kFigmaGold),
      (title: 'MIDDLE SHELF • DRY GOODS & GRAINS', icon: Icons.grain_rounded, color: kFigmaTerracotta),
      (title: 'LOWER RACK • HEAVY CONTAINERS & LIQUIDS', icon: Icons.local_drink_rounded, color: const Color(0xFF2980B9)),
    ];

    for (int i = 0; i < stocks.length; i += 3) {
      final chunk = stocks.sublist(i, (i + 3 > stocks.length) ? stocks.length : i + 3);
      final metaIndex = (i ~/ 3) % shelfMeta.length; // cycle if more than 3 shelves
      final meta = shelfMeta[metaIndex];
      
      shelfWidgets.add(
        _PantryShelf(
          title: meta.title,
          icon: meta.icon,
          stocks: chunk,
          store: store,
          accentColor: meta.color,
          shelfOffset: i, // accurate offset index for sensor mappings
        )
      );
      shelfWidgets.add(SizedBox(height: 28.h));
    }

    return ListView(
      padding: EdgeInsets.only(top: 190.h, bottom: 100.h, left: 16.w, right: 16.w),
      children: [
        _InventorySummary(stocks: stocks),
        SizedBox(height: 24.h),
        ...shelfWidgets,
      ],
    );
  }
}

// ── RUSTIC WOODEN KITCHEN SIGNBOARD HEADER ─────────────────────────────────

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
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  const Color(0xFF2C1C18),
                  const Color(0xFF1A0E0B),
                ]
              : [
                  const Color(0xFF8D6E63),
                  const Color(0xFF5D4037),
                ],
        ),
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(
          color: const Color(0xFFD7CCC8).withValues(alpha: 0.35),
          width: 1.5.w,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.2),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(top: 0, left: 0, child: _buildBrassRivet()),
          Positioned(top: 0, right: 0, child: _buildBrassRivet()),
          Positioned(bottom: 0, left: 0, child: _buildBrassRivet()),
          Positioned(bottom: 0, right: 0, child: _buildBrassRivet()),

          Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(6.w),
                          decoration: BoxDecoration(
                            color: kFigmaGold.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                            border: Border.all(color: kFigmaGold.withValues(alpha: 0.5)),
                          ),
                          child: Icon(Icons.kitchen_rounded, size: 16.sp, color: kFigmaGold),
                        ),
                        SizedBox(width: 10.w),
                        Text(
                          'PANTRY HEALTH SIGNBOARD',
                          style: GoogleFonts.fraunces(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            color: kFigmaWhite,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: kFigmaGold,
                        borderRadius: BorderRadius.circular(10.r),
                        boxShadow: [
                          BoxShadow(color: kFigmaGold.withValues(alpha: 0.4), blurRadius: 6),
                        ],
                      ),
                      child: Text(
                        '${stocks.length} SHELF JARS',
                        style: GoogleFonts.workSans(
                          fontSize: 9.sp,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF3E2723),
                        ),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 16.h),

                Row(
                  children: [
                    Expanded(
                      child: _buildEngravedPlaqueChip('Adequate', '$ok', kFigmaSage, isDark),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: _buildEngravedPlaqueChip('Low Stock', '$low', kFigmaGold, isDark),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: _buildEngravedPlaqueChip('Critical', '$critical', kFigmaDanger, isDark),
                    ),
                  ],
                ),

                SizedBox(height: 14.h),

                ClipRRect(
                  borderRadius: BorderRadius.circular(6.r),
                  child: LinearProgressIndicator(
                    value: stocks.isNotEmpty ? (ok / stocks.length).clamp(0.0, 1.0) : 1.0,
                    minHeight: 6.h,
                    backgroundColor: Colors.black.withValues(alpha: 0.3),
                    valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fade(duration: 400.ms).slideY(begin: 0.1);
  }

  Widget _buildBrassRivet() {
    return Container(
      width: 8.w,
      height: 8.w,
      decoration: BoxDecoration(
        color: kFigmaGold,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 2),
        ],
      ),
    );
  }

  Widget _buildEngravedPlaqueChip(String label, String count, Color color, bool isDark) {
    return Container(
      padding: EdgeInsets.all(10.w),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            count,
            style: GoogleFonts.fraunces(
              fontSize: 18.sp,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            label,
            style: GoogleFonts.workSans(
              fontSize: 9.sp,
              fontWeight: FontWeight.w700,
              color: kFigmaWhite.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}

// ── VISUAL PANTRY SHELF COMPONENT ──────────────────────────────────────────

class _PantryShelf extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<KMaterialStock> stocks;
  final KitchenStore store;
  final Color accentColor;
  final int shelfOffset;

  const _PantryShelf({
    required this.title,
    required this.icon,
    required this.stocks,
    required this.store,
    this.accentColor = kFigmaTerracotta,
    this.shelfOffset = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 6.h),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(6.w),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 14.sp, color: accentColor),
              ),
              SizedBox(width: 8.w),
              Text(
                title,
                style: GoogleFonts.workSans(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: isDark ? kFigmaCream2.withValues(alpha: 0.8) : kFigmaCharcoalSoft,
                ),
              ),
              const Spacer(),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: isDark ? kFigmaDarkElevated : kFigmaWhite,
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(color: accentColor.withValues(alpha: 0.4)),
                ),
                child: Text(
                  '${stocks.length} JARS',
                  style: GoogleFonts.workSans(
                    fontSize: 9.sp,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 8.h),

        SizedBox(
          height: 240.h,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                bottom: 14.h,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: 8.w),
                  itemCount: stocks.length,
                  separatorBuilder: (_, __) => SizedBox(width: 14.w),
                  itemBuilder: (context, idx) {
                    final stock = stocks[idx];
                    final KPrediction? pred;
                    if (store.predictionsAsync case AsyncData(value: final p)) {
                      pred = p.where((x) => x.material == stock.name).firstOrNull;
                    } else {
                      pred = null;
                    }
                    return _PantryCanister(
                      stock: stock,
                      pred: pred,
                      colorIndex: idx + shelfOffset,
                    );
                  },
                ),
              ),

              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  height: 18.h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: isDark
                          ? [
                              const Color(0xFF3E2723),
                              const Color(0xFF1B0000),
                            ]
                          : [
                              const Color(0xFFD7CCC8),
                              const Color(0xFFA1887F),
                            ],
                    ),
                    borderRadius: BorderRadius.circular(6.r),
                    border: Border.all(
                      color: isDark ? const Color(0xFF5D4037) : const Color(0xFF8D6E63),
                      width: 1.w,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 12.w,
                        decoration: BoxDecoration(
                          color: kFigmaGold,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(5.r),
                            bottomLeft: Radius.circular(5.r),
                          ),
                        ),
                      ),
                      Container(
                        width: 12.w,
                        decoration: BoxDecoration(
                          color: kFigmaGold,
                          borderRadius: BorderRadius.only(
                            topRight: Radius.circular(5.r),
                            bottomRight: Radius.circular(5.r),
                          ),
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
    ).animate().fade(duration: 400.ms).slideY(begin: 0.1);
  }
}

// ── SMART PANTRY CANISTER / JAR ITEM ───────────────────────────────────────

class _PantryCanister extends StatelessWidget {
  final KMaterialStock stock;
  final KPrediction? pred;
  final int colorIndex;

  const _PantryCanister({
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
        width: 155.w,
        decoration: const BoxDecoration(
          color: Colors.transparent,
        ),
        child: Column(
          children: [
            // Canister Lid Cap styled with jar color accent
            Container(
              width: 60.w,
              height: 14.h,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    invColor.withValues(alpha: 0.9),
                    invColor.withValues(alpha: 0.6),
                  ],
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(6.r)),
                boxShadow: isDark ? [] : [
                  BoxShadow(
                    color: invColor.withValues(alpha: 0.35),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
            SizedBox(height: 2.h),

            Expanded(
              child: Container(
                width: 145.w,
                decoration: BoxDecoration(
                  color: (isDark ? kFigmaDarkCard : kFigmaWhite).withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: invLevel == InventoryLevel.critical
                        ? kFigmaDanger
                        : invLevel == InventoryLevel.low
                            ? kFigmaGold
                            : invColor.withValues(alpha: 0.5),
                    width: invLevel == InventoryLevel.critical ? 1.8.w : 1.2.w,
                  ),
                  boxShadow: isDark ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ] : [
                    BoxShadow(
                      color: invColor.withValues(alpha: 0.08),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Stack(
                  clipBehavior: Clip.antiAlias,
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(19.r),
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: stock.fillFraction.clamp(0.05, 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    invColor.withValues(alpha: 0.45),
                                    invColor.withValues(alpha: 0.85),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    Padding(
                      padding: EdgeInsets.all(10.w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                                decoration: BoxDecoration(
                                  color: invColor,
                                  borderRadius: BorderRadius.circular(8.r),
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
                              GestureDetector(
                                onTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Added ${stock.name} to shopping list', style: GoogleFonts.workSans()),
                                      backgroundColor: kFigmaSage,
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: EdgeInsets.all(4.w),
                                  decoration: BoxDecoration(
                                    color: (isDark ? kFigmaDarkBg : kFigmaWhite).withValues(alpha: 0.9),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4),
                                    ],
                                  ),
                                  child: Icon(Icons.add_shopping_cart_rounded, size: 12.sp, color: invColor),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),

                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(8.w),
                            decoration: BoxDecoration(
                              color: (isDark ? kFigmaDarkBg : kFigmaCream2).withValues(alpha: 0.95),
                              borderRadius: BorderRadius.circular(12.r),
                              border: Border.all(
                                color: (isDark ? kFigmaWhite : kFigmaCharcoal).withValues(alpha: 0.08),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  stock.name,
                                  style: GoogleFonts.fraunces(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.sp,
                                    color: isDark ? kFigmaWhite : kFigmaCharcoal,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                SizedBox(height: 2.h),
                                Text(
                                  formatWeight(stock.currentGrams, compact: true),
                                  style: GoogleFonts.workSans(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.sp,
                                    color: invColor,
                                  ),
                                ),
                                if (pred != null && pred!.dailyAvgGrams > 0) ...[
                                  SizedBox(height: 2.h),
                                  Text(
                                    '${pred!.daysRemaining}d left',
                                    style: GoogleFonts.workSans(
                                      fontSize: 9.sp,
                                      fontWeight: FontWeight.w700,
                                      color: isDark ? kFigmaCream2.withValues(alpha: 0.7) : kFigmaCharcoalSoft,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _jarPalette = [
    Color(0xFFE0533C), // Terracotta Crimson
    Color(0xFF2980B9), // Azure Blue
    Color(0xFF27AE60), // Emerald Green
    Color(0xFF8E44AD), // Amethyst Purple
    Color(0xFFD35400), // Amber Orange
    Color(0xFF16A085), // Teal Mint
    Color(0xFFF39C12), // Saffron Gold
    Color(0xFFC0392B), // Rose Red
    Color(0xFF7B5234), // Espresso Brown
    Color(0xFF008080), // Deep Teal
  ];

  Color _invColor(InventoryLevel l) {
    final paletteIdx = (stock.name.hashCode.abs() + (colorIndex * 3)) % _jarPalette.length;
    return _jarPalette[paletteIdx];
  }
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
