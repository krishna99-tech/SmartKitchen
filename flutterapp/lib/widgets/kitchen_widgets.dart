
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/colors.dart';
import '../models/kitchen_models.dart';
import '../core/utils/formatters.dart';
import 'kit.dart';
import 'figma_components.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';

// ─────────────────────────────────────────────────────────────────────────────
// MaterialStockCard — Figma redesign
// Warm card, LiquidBowl fill indicator, terracotta accent, Work Sans / Fraunces
// ─────────────────────────────────────────────────────────────────────────────

class MaterialStockCard extends StatelessWidget {
  final KMaterialStock stock;
  final KPrediction? prediction;
  final int colorIndex;
  final double? liveWeightGrams;

  const MaterialStockCard({
    super.key,
    required this.stock,
    this.prediction,
    this.colorIndex = 0,
    this.liveWeightGrams,
  });

  @override
  Widget build(BuildContext context) {
    final accent = figmaMaterialAccent(colorIndex);
    final displayGrams = liveWeightGrams ?? stock.currentGrams;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Compute fill fraction for LiquidBowl
    final maxGrams = stock.weeklyLimitGrams > 0
        ? stock.weeklyLimitGrams
        : (stock.currentGrams > 0 ? stock.currentGrams * 1.5 : 1000.0);
    final fillFraction = (displayGrams / maxGrams).clamp(0.0, 1.0);

    // Health colour
    final healthColor = switch (stock.healthLevel) {
      HealthLevel.exceeded => kFigmaDanger,
      HealthLevel.warning => kFigmaGold,
      HealthLevel.good => kFigmaSage,
      _ => kFigmaCharcoalSoft,
    };

    final healthLabel = switch (stock.healthLevel) {
      HealthLevel.exceeded => 'EXCEEDED',
      HealthLevel.warning => 'WARNING',
      HealthLevel.good => 'HEALTHY',
      _ => 'NO LIMIT',
    };

    return FigmaCard(
      padding: EdgeInsets.all(20.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ───────────────────────────────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Liquid bowl fill indicator
              LiquidBowl(
                fraction: fillFraction,
                color: accent,
                size: 56,
                child: Icon(Icons.kitchen_rounded,
                    color: kFigmaWhite, size: 22.sp),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            stock.name,
                            style: GoogleFonts.fraunces(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.w600,
                              color: isDark ? kFigmaWhite : kFigmaCharcoal,
                              letterSpacing: -0.3,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (liveWeightGrams != null) ...[
                          SizedBox(width: 6.w),
                          LiveDot(size: 7.w, color: accent),
                        ],
                      ],
                    ),
                    SizedBox(height: 5.h),
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 10.w, vertical: 3.h),
                          decoration: BoxDecoration(
                            color: isDark ? kFigmaDarkElevated : kFigmaCream2,
                            borderRadius: BorderRadius.circular(20.r),
                            border: Border.all(
                                color: isDark ? kFigmaDarkLine : kFigmaLine),
                          ),
                          child: Text(
                            formatWeight(displayGrams),
                            style: GoogleFonts.workSans(
                              fontSize: 12.sp,
                              color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        SizedBox(width: 6.w),
                        FigmaBadge(label: healthLabel, color: healthColor),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: 16.h),

          // ── Premium Last Use Badge ─────────────────────────────────────────
          if (stock.lastConsumedAt != null || stock.lastConsumedGrams != null) ...[
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: isDark ? kFigmaDarkElevated.withValues(alpha: 0.5) : kFigmaWhite,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                    color: accent.withValues(alpha: 0.15), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Beautiful Icon Box
                  Container(
                    width: 44.w,
                    height: 44.w,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Center(
                      child: Icon(Icons.bolt_rounded, size: 24.sp, color: accent),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  // Text Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Last Activity',
                          style: GoogleFonts.workSans(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w600,
                            color: isDark ? kFigmaCream2.withValues(alpha: 0.7) : kFigmaCharcoalSoft,
                            letterSpacing: 0.5,
                          ),
                        ),
                        if (stock.lastConsumedAt != null) ...[
                          SizedBox(height: 2.h),
                          Text(
                            formatTimestamp(stock.lastConsumedAt!.toString()),
                            style: GoogleFonts.workSans(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: isDark ? kFigmaWhite : kFigmaCharcoal,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  // Amount Badge
                  if (stock.lastConsumedGrams != null)
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(20.r),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Text(
                        formatWeight(stock.lastConsumedGrams!, compact: true),
                        style: GoogleFonts.fraunces(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w800,
                          color: kFigmaWhite,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: 16.h),
          ],

          // ── Today stat ──────────────────────────────────────────────────
          Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: isDark ? kFigmaDarkElevated : kFigmaCream2,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _statCol(
                    context,
                    label: 'PRESENT',
                    value: formatWeight(displayGrams, compact: true),
                    color: accent,
                  ),
                ),
                Expanded(
                  child: _statCol(
                    context,
                    label: 'TODAY',
                    value: formatWeight(stock.usedTodayGrams, compact: true),
                    color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                  ),
                ),
                Expanded(
                  child: _statCol(
                    context,
                    label: 'YESTERDAY',
                    value: formatWeight(stock.usedYesterdayGrams, compact: true),
                    color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    )
        .animate()
        .fade(duration: 350.ms)
        .slideY(begin: 0.06, curve: Curves.easeOut);
  }

  Widget _statCol(
    BuildContext context, {
    required String label,
    required String value,
    required Color color,
    String? sublabel,
    bool isSmall = false,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      child: Column(
        children: [
          Text(
            label,
            style: GoogleFonts.workSans(
              fontSize: 9.sp,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: kFigmaCharcoalSoft,
            ),
          ),
          SizedBox(height: 3.h),
          Text(
            value,
            style: GoogleFonts.workSans(
              fontSize: isSmall ? 11.sp : 15.sp,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: -0.3,
            ),
            textAlign: TextAlign.center,
          ),
          if (sublabel != null) ...[
            SizedBox(height: 2.h),
            Text(
              sublabel,
              style: GoogleFonts.workSans(
                fontSize: 9.sp,
                color: kFigmaCharcoalSoft,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}


// ─────────────────────────────────────────────────────────────────────────────
// QuickStatsRow — Figma stat cards, cream2 bg
// ─────────────────────────────────────────────────────────────────────────────

class QuickStatsRow extends StatelessWidget {
  final List<KMaterialStock> inventory;
  final List<KEvent> activity;

  const QuickStatsRow(
      {super.key, required this.inventory, required this.activity});

  @override
  Widget build(BuildContext context) {
    double usedToday = 0, usedWeek = 0;
    for (final i in inventory) {
      usedToday += i.usedTodayGrams;
      usedWeek += i.usedThisWeekGrams;
    }
    int cooking = 0, refills = 0;
    for (final a in activity) {
      if (a.isConsumption && !a.isTare) cooking++;
      if (a.isRefill && !a.isTare) refills++;
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      clipBehavior: Clip.none,
      child: Row(
        children: [
          _StatCard(
              icon: Icons.today_outlined,
              value: formatWeight(usedToday, compact: true),
              label: 'Today',
              color: kFigmaTerracotta),
          SizedBox(width: 14.w),
          _StatCard(
              icon: Icons.date_range_outlined,
              value: formatWeight(usedWeek, compact: true),
              label: 'This Week',
              color: kFigmaGold),
          SizedBox(width: 14.w),
          _StatCard(
              icon: Icons.restaurant_outlined,
              value: '$cooking',
              label: 'Cooking',
              color: kFigmaSage),
          SizedBox(width: 14.w),
          _StatCard(
              icon: Icons.refresh_outlined,
              value: '$refills',
              label: 'Refills',
              color: kFigmaTerraDeep),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _StatCard(
      {required this.icon,
      required this.value,
      required this.label,
      required this.color});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: 110.w,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 12.w),
        decoration: BoxDecoration(
          color: isDark ? kFigmaDarkCard : kFigmaWhite,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: kFigmaCharcoal.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          children: [
            Container(
              width: 38.w,
              height: 38.w,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18.sp, color: color),
            ),
            SizedBox(height: 10.h),
            Text(
              value,
              style: GoogleFonts.fraunces(
                fontWeight: FontWeight.w700,
                fontSize: 15.sp,
                letterSpacing: -0.3,
                color: color,
              ),
            ),
            SizedBox(height: 3.h),
            Text(
              label,
              style: GoogleFonts.workSans(
                fontSize: 10.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// KitchenSessionTile — Smart paired kitchen session block
// ─────────────────────────────────────────────────────────────────────────────

class KitchenSessionTile extends StatelessWidget {
  final DateTime startTime;
  final DateTime? endTime;
  final bool isOngoing;
  final int itemCount;
  final List<KEvent> items;
  final VoidCallback? onTap;

  const KitchenSessionTile({
    super.key,
    required this.startTime,
    this.endTime,
    this.isOngoing = false,
    this.itemCount = 0,
    this.items = const [],
    this.onTap,
  });

  Duration get duration {
    final end = endTime ?? (isOngoing ? DateTime.now() : startTime);
    final diff = end.difference(startTime);
    return diff.isNegative ? Duration.zero : diff;
  }

  String get durationString {
    if (isOngoing) {
      final elapsed = DateTime.now().difference(startTime);
      final m = elapsed.inMinutes;
      return m <= 0 ? 'Just started' : '${m}m active';
    }
    final mins = duration.inMinutes;
    if (mins < 1) {
      final secs = duration.inSeconds;
      return secs <= 0 ? '< 1 min' : '${secs}s duration';
    }
    if (mins < 60) return '$mins min${mins > 1 ? 's' : ''} duration';
    final hrs = mins ~/ 60;
    final remMins = mins % 60;
    return remMins > 0 ? '${hrs}h ${remMins}m' : '${hrs}h duration';
  }

  String _timeOnly(DateTime dt) {
    final h = dt.hour;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = h >= 12 ? 'PM' : 'AM';
    final hr12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$hr12:$m $ampm';
  }

  String _dateOnly(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[dt.month - 1]} ${dt.day}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? kFigmaDarkCard : kFigmaWhite;
    final borderColor = isDark ? kFigmaDarkLine : kFigmaLine;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: isOngoing ? kFigmaSage.withValues(alpha: 0.6) : borderColor,
          width: isOngoing ? 1.5.w : 1.w,
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header: Icon + Title + Duration Pill ──
          Row(
            children: [
              Container(
                width: 32.w,
                height: 32.w,
                decoration: BoxDecoration(
                  color: (isOngoing ? kFigmaSage : kFigmaTerracotta).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Center(
                  child: Icon(
                    isOngoing ? Icons.soup_kitchen_rounded : Icons.restaurant_rounded,
                    size: 16.sp,
                    color: isOngoing ? kFigmaSage : kFigmaTerracotta,
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isOngoing ? 'ACTIVE KITCHEN VISIT' : 'KITCHEN VISIT',
                    style: GoogleFonts.workSans(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w800,
                      color: isOngoing ? kFigmaSage : (isDark ? kFigmaWhite : kFigmaCharcoal),
                      letterSpacing: 0.6,
                    ),
                  ),
                  Text(
                    _dateOnly(startTime),
                    style: GoogleFonts.workSans(
                      fontSize: 10.sp,
                      color: isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              // Duration Pill Badge
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: (isOngoing ? kFigmaSage : kFigmaTerracotta).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: (isOngoing ? kFigmaSage : kFigmaTerracotta).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isOngoing) ...[
                      Container(
                        width: 6.w,
                        height: 6.w,
                        decoration: const BoxDecoration(
                          color: kFigmaSage,
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 6.w),
                    ],
                    Text(
                      isOngoing ? 'LIVE NOW' : durationString,
                      style: GoogleFonts.courierPrime(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w700,
                        color: isOngoing ? kFigmaSage : kFigmaTerracotta,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: 16.h),

          // ── Connected Span Bracket ──
          Padding(
            padding: EdgeInsets.only(left: 4.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 🟢 Arrival Point
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 10.w,
                      height: 10.w,
                      decoration: BoxDecoration(
                        color: kFigmaSage,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: kFigmaSage.withValues(alpha: 0.5), blurRadius: 4),
                        ],
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Text(
                      _timeOnly(startTime),
                      style: GoogleFonts.courierPrime(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: isDark ? kFigmaWhite : kFigmaCharcoal,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      'User Entered (Motion detected)',
                      style: GoogleFonts.workSans(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: isDark ? kFigmaCream2 : kFigmaCharcoal,
                      ),
                    ),
                  ],
                ),

                // ── Vertical Connector Line & Ingredients Used ──
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: EdgeInsets.only(left: 4.5.w),
                      width: 1.5.w,
                      height: items.isNotEmpty ? 42.h : 24.h,
                      color: isDark ? kFigmaDarkLine : kFigmaLine,
                    ),
                    SizedBox(width: 16.w),
                    Expanded(
                      child: items.isNotEmpty
                          ? Padding(
                              padding: EdgeInsets.symmetric(vertical: 6.h),
                              child: Wrap(
                                spacing: 6.w,
                                runSpacing: 4.h,
                                children: items.map((it) {
                                  return Container(
                                    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? kFigmaWhite.withValues(alpha: 0.05)
                                          : kFigmaCream2.withValues(alpha: 0.5),
                                      borderRadius: BorderRadius.circular(8.r),
                                    ),
                                    child: Text(
                                      it.isTare
                                          ? 'Zeroed ${it.material}'
                                          : '${it.isConsumption ? "-" : "+"}${formatWeight(it.amountGrams, compact: true)} ${it.material}',
                                      style: GoogleFonts.workSans(
                                        fontSize: 10.sp,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? kFigmaWhite : kFigmaCharcoal,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            )
                          : Padding(
                              padding: EdgeInsets.symmetric(vertical: 4.h),
                              child: Text(
                                itemCount > 0 ? '$itemCount items weighed' : 'Quick visit • No scales used',
                                style: GoogleFonts.workSans(
                                  fontSize: 11.sp,
                                  color: isDark ? kFigmaCream2.withValues(alpha: 0.4) : kFigmaCharcoalSoft,
                                ),
                              ),
                            ),
                    ),
                  ],
                ),

                // 🟠 Departure Point (or Ongoing Indicator)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 10.w,
                      height: 10.w,
                      decoration: BoxDecoration(
                        color: isOngoing ? kFigmaSage : kFigmaTerracotta,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: (isOngoing ? kFigmaSage : kFigmaTerracotta).withValues(alpha: 0.4),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Text(
                      isOngoing ? 'Active now' : _timeOnly(endTime ?? startTime),
                      style: GoogleFonts.courierPrime(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: isOngoing ? kFigmaSage : (isDark ? kFigmaWhite : kFigmaCharcoal),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      isOngoing ? 'Still in kitchen' : 'User Left (Area vacated)',
                      style: GoogleFonts.workSans(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: isDark ? kFigmaCream2 : kFigmaCharcoal,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fade(duration: 300.ms).slideY(begin: 0.05);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// EventTile — warm farmhouse row
// ─────────────────────────────────────────────────────────────────────────────

class EventTile extends StatelessWidget {
  final KEvent event;
  final int colorIndex;
  final bool inSession;

  const EventTile({super.key, required this.event, this.colorIndex = 0, this.inSession = false});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (event.isPresence) {
      final isOccupied = event.isOccupied;
      final accent = isOccupied ? kFigmaSage : kFigmaCharcoalSoft;
      final statusLabel = isOccupied ? 'MOTION DETECTED' : 'KITCHEN CLEAR';
      final titleText = isOccupied ? 'User Entered Kitchen' : 'User Left Kitchen';
      final detailText = isOccupied
          ? 'Motion detected near smart scale. Kitchen session active.'
          : 'No motion detected. Kitchen area is now clear.';

      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Timeline & Timestamp ──
            SizedBox(
              width: 70.w,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  SizedBox(height: 20.h),
                  Text(
                    _timeOnly(event.happenedAt),
                    style: GoogleFonts.workSans(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.sp,
                      color: isDark ? kFigmaWhite : kFigmaCharcoal,
                    ),
                  ),
                  Text(
                    _dateOnly(event.happenedAt),
                    style: GoogleFonts.workSans(
                      fontWeight: FontWeight.w500,
                      fontSize: 10.sp,
                      color: isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft,
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(width: 14.w),

            // ── Connecting Line & Radar/Sensor Pulse Node ──
            Column(
              children: [
                Container(
                  width: 2.w,
                  height: 24.h,
                  color: accent.withValues(alpha: 0.3),
                ),
                Container(
                  width: 14.w,
                  height: 14.w,
                  decoration: BoxDecoration(
                    color: isDark ? kFigmaDarkBg : kFigmaWhite,
                    shape: BoxShape.circle,
                    border: Border.all(color: accent, width: 3.w),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: isOccupied ? 0.5 : 0.2),
                        blurRadius: isOccupied ? 8 : 4,
                        spreadRadius: isOccupied ? 2 : 0,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2.w,
                    color: accent.withValues(alpha: 0.15),
                  ),
                ),
              ],
            ),

            SizedBox(width: 16.w),

            // ── Option 1: Modern IoT Radar Presence Card ──
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: 16.h, right: 16.w),
                child: Container(
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: isDark ? 0.10 : 0.06),
                    borderRadius: BorderRadius.only(
                      topRight: Radius.circular(20.r),
                      bottomRight: Radius.circular(20.r),
                      bottomLeft: Radius.circular(20.r),
                      topLeft: Radius.circular(4.r), // Sharp corner pointing to timeline node
                    ),
                    border: Border.all(
                      color: accent.withValues(alpha: isOccupied ? 0.35 : 0.2),
                      width: 1.w,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row: Status Radar Badge + Hardware Sensor Pill
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                            decoration: BoxDecoration(
                              color: isOccupied
                                  ? accent.withValues(alpha: 0.2)
                                  : (isDark ? kFigmaWhite.withValues(alpha: 0.08) : kFigmaLine),
                              borderRadius: BorderRadius.circular(12.r),
                              border: Border.all(color: accent.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6.w,
                                  height: 6.w,
                                  decoration: BoxDecoration(
                                    color: isOccupied ? accent : kFigmaCharcoalSoft,
                                    shape: BoxShape.circle,
                                    boxShadow: isOccupied
                                        ? [
                                            BoxShadow(
                                              color: accent.withValues(alpha: 0.6),
                                              blurRadius: 4,
                                              spreadRadius: 1,
                                            )
                                          ]
                                        : null,
                                  ),
                                ),
                                SizedBox(width: 6.w),
                                Text(
                                  statusLabel,
                                  style: GoogleFonts.workSans(
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w800,
                                    color: isOccupied ? accent : (isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                            decoration: BoxDecoration(
                              color: isDark ? kFigmaWhite.withValues(alpha: 0.05) : kFigmaCream2.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(12.r),
                              border: Border.all(
                                color: isDark ? kFigmaWhite.withValues(alpha: 0.1) : kFigmaLine,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.sensors_rounded,
                                  size: 11.sp,
                                  color: accent,
                                ),
                                SizedBox(width: 4.w),
                                Text(
                                  'PIR RADAR',
                                  style: GoogleFonts.workSans(
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 10.h),

                      // Card Title
                      Text(
                        titleText,
                        style: GoogleFonts.fraunces(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w700,
                          color: isDark ? kFigmaWhite : kFigmaCharcoal,
                        ),
                      ),
                      SizedBox(height: 4.h),

                      // Detail Text
                      Text(
                        detailText,
                        style: GoogleFonts.workSans(
                          fontSize: 13.sp,
                          color: isDark ? kFigmaCream2.withValues(alpha: 0.8) : kFigmaCharcoalSoft,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ).animate().fade(duration: 300.ms).slideX(begin: 0.05);
    }

    final isTare = event.isTare;
    final accent = event.isPresence
        ? kFigmaTerraDeep
        : isTare
            ? const Color(0xFF00B4D8)
            : event.isRefill
                ? kFigmaSage
                : event.isAlert
                    ? kFigmaDanger
                    : kFigmaTerracotta;
    final icon = event.isPresence
        ? Icons.directions_walk_outlined
        : isTare
            ? Icons.scale_rounded
            : event.isRefill
                ? Icons.shopping_basket_outlined
                : event.isAlert
                    ? Icons.warning_amber_rounded
                    : Icons.restaurant_outlined;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Timeline & Timestamp ──
          SizedBox(
            width: 70.w,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SizedBox(height: 20.h),
                Text(
                  _timeOnly(event.happenedAt), 
                  style: GoogleFonts.workSans(
                    fontWeight: FontWeight.w700, 
                    fontSize: 12.sp, 
                    color: isDark ? kFigmaWhite : kFigmaCharcoal
                  )
                ),
                Text(
                  _dateOnly(event.happenedAt),
                  style: GoogleFonts.workSans(
                    fontWeight: FontWeight.w500, 
                    fontSize: 10.sp, 
                    color: isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft
                  )
                ),
              ],
            ),
          ),
          
          SizedBox(width: 14.w),
          
          // ── Connecting Line & Node ──
          Column(
            children: [
              Container(
                width: 2.w,
                height: 24.h,
                color: accent.withValues(alpha: 0.3),
              ),
              Container(
                width: 12.w,
                height: 12.w,
                decoration: BoxDecoration(
                  color: isDark ? kFigmaDarkBg : kFigmaWhite,
                  shape: BoxShape.circle,
                  border: Border.all(color: accent, width: 3.w),
                  boxShadow: [
                    BoxShadow(color: accent.withValues(alpha: 0.4), blurRadius: 6, spreadRadius: 1)
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  width: 2.w,
                  color: accent.withValues(alpha: 0.15),
                ),
              ),
            ],
          ),
          
          SizedBox(width: 16.w),
          
          // ── Event Content Glass Bubble ──
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: 16.h, right: 16.w),
              child: Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(20.r),
                    bottomRight: Radius.circular(20.r),
                    bottomLeft: Radius.circular(20.r),
                    topLeft: Radius.circular(4.r), // Sharp corner pointing to dot
                  ),
                  border: Border.all(color: accent.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(icon, size: 16.sp, color: accent),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Text(
                            event.title.isNotEmpty ? event.title : event.material,
                            style: GoogleFonts.fraunces(
                              fontWeight: FontWeight.w700,
                              fontSize: 16.sp,
                              color: isDark ? kFigmaWhite : kFigmaCharcoal,
                            ),
                          ),
                        ),
                        if (event.amountGrams > 0)
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                            child: Text(
                              formatWeight(event.amountGrams, compact: true),
                              style: GoogleFonts.workSans(
                                fontSize: 11.sp,
                                color: kFigmaWhite,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (event.detail.isNotEmpty) ...[
                      SizedBox(height: 8.h),
                      Text(
                        event.detail,
                        style: GoogleFonts.workSans(
                          color: isDark ? kFigmaCream2.withValues(alpha: 0.8) : kFigmaCharcoalSoft,
                          fontSize: 13.sp,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ).animate().fade(duration: 300.ms).slideX(begin: 0.05);
  }

  String _timeOnly(DateTime dt) {
    final hr = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final min = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hr:$min $ampm';
  }

  String _dateOnly(DateTime dt) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[dt.month-1]} ${dt.day}';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ShoppingTile — urgency dot + pill badge using Figma danger/gold/sage
// ─────────────────────────────────────────────────────────────────────────────

class ShoppingTile extends StatelessWidget {
  final KShoppingItem item;

  const ShoppingTile({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCritical = item.urgency == 'Critical';
    final isLow = item.urgency == 'Low';
    final color = isCritical
        ? kFigmaDanger
        : isLow
            ? kFigmaGold
            : kFigmaSage;
    final urgencyLabel = isCritical
        ? 'CRITICAL'
        : isLow
            ? 'LOW'
            : 'OK';

    final pct = item.targetGrams > 0
        ? (item.currentGrams / item.targetGrams).clamp(0.0, 1.0)
        : 0.0;

    // A Kanban-style block: a compact square card
    return Container(
      width: 150.w,
      height: 150.w, // Make it square
      margin: EdgeInsets.only(right: 12.w, bottom: 12.h),
      child: Stack(
        children: [
          FigmaCard(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    urgencyLabel,
                    style: GoogleFonts.workSans(
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: color,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  item.material,
                  style: GoogleFonts.fraunces(
                    fontWeight: FontWeight.w700,
                    fontSize: 18.sp,
                    color: isDark ? kFigmaWhite : kFigmaCharcoal,
                    letterSpacing: -0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 8.h),
                KProgressBar(fraction: pct, color: color, height: 4, radius: 2),
                SizedBox(height: 8.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'HAVE',
                      style: GoogleFonts.workSans(
                        fontSize: 8.sp,
                        fontWeight: FontWeight.w700,
                        color: isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft,
                      ),
                    ),
                    Text(
                      formatWeight(item.currentGrams, compact: true),
                      style: GoogleFonts.workSans(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w700,
                        color: isDark ? kFigmaWhite : kFigmaCharcoal,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Background Urgency Watermark (layered on top but clipped by FigmaCard's shape if we wanted, 
          // but we'll just put it positioned inside the card bounds with ignore pointer)
          Positioned(
            right: -10.w,
            bottom: -5.h,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.05,
                child: Text(
                  urgencyLabel.substring(0, 3), // Just first 3 chars for a massive watermark
                  style: GoogleFonts.fraunces(
                    fontWeight: FontWeight.w900,
                    fontSize: 60.sp,
                    color: color,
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

// ─────────────────────────────────────────────────────────────────────────────
// NotifTile — warm icon circle + body typography
// ─────────────────────────────────────────────────────────────────────────────

class NotifTile extends StatelessWidget {
  final KNotification notif;
  final VoidCallback onDismiss;

  const NotifTile({super.key, required this.notif, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Determine the glow/border color.
    const color = kFigmaTerracotta;

    return Padding(
      padding: EdgeInsets.only(bottom: 12.h, left: 8.w, right: 8.w),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: isDark ? kFigmaDarkBg : kFigmaWhite,
          borderRadius: BorderRadius.circular(40.r), // Maximum pill radius
          border: Border.all(color: color.withValues(alpha: 0.5), width: 1.5.w),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.15),
              blurRadius: 16,
              spreadRadius: 2,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center, // Center aligned for pill look
          children: [
            Container(
              padding: EdgeInsets.all(8.w),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.notifications_active_rounded,
                color: color,
                size: 16.sp,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min, // Keep pill tight
                children: [
                  Text(
                    notif.title.isEmpty ? notif.body : notif.title,
                    style: GoogleFonts.workSans(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.sp,
                      letterSpacing: -0.2,
                      color: isDark ? kFigmaWhite : kFigmaCharcoal,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (notif.title.isNotEmpty) ...[
                    SizedBox(height: 2.h),
                    Text(
                      notif.body,
                      style: GoogleFonts.workSans(
                        fontSize: 11.sp,
                        color: isDark ? kFigmaCream2.withValues(alpha: 0.8) : kFigmaCharcoalSoft,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(width: 8.w),
            GestureDetector(
              onTap: onDismiss,
              child: Container(
                padding: EdgeInsets.all(6.w),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.black12,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.close_rounded,
                  size: 14.sp,
                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                ),
              ),
            ),
          ],
        ),
      ).animate().fade(duration: 250.ms).slideY(begin: -0.1),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// BentoMaterialCard — Figma redesign for Bento Layout
// ─────────────────────────────────────────────────────────────────────────────

class BentoMaterialCard extends StatelessWidget {
  final KMaterialStock stock;
  final KPrediction? prediction;
  final int colorIndex;
  final double? liveWeightGrams;

  const BentoMaterialCard({
    super.key,
    required this.stock,
    this.prediction,
    this.colorIndex = 0,
    this.liveWeightGrams,
  });

  @override
  Widget build(BuildContext context) {
    final accent = figmaMaterialAccent(colorIndex);
    final displayGrams = liveWeightGrams ?? stock.currentGrams;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final maxGrams = stock.weeklyLimitGrams > 0
        ? stock.weeklyLimitGrams
        : (stock.currentGrams > 0 ? stock.currentGrams * 1.5 : 1000.0);
    final fillFraction = (displayGrams / maxGrams).clamp(0.0, 1.0);

    // Health color and label
    final healthColor = switch (stock.healthLevel) {
      HealthLevel.exceeded => kFigmaDanger,
      HealthLevel.warning => kFigmaGold,
      HealthLevel.good => kFigmaSage,
      _ => kFigmaCharcoalSoft,
    };

    final healthLabel = switch (stock.healthLevel) {
      HealthLevel.exceeded => 'EXCEEDED',
      HealthLevel.warning => 'WARNING',
      HealthLevel.good => 'HEALTHY',
      _ => 'NO LIMIT',
    };

    return FigmaCard(
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LiquidBowl(
                fraction: fillFraction,
                color: accent,
                size: 44,
                child: Icon(Icons.kitchen_rounded, color: kFigmaWhite, size: 18.sp),
              ),
              if (liveWeightGrams != null) LiveDot(size: 7.w, color: accent),
            ],
          ),
          SizedBox(height: 12.h),
          Text(
            stock.name,
            style: GoogleFonts.fraunces(
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              color: isDark ? kFigmaWhite : kFigmaCharcoal,
              letterSpacing: -0.3,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 6.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PRESENT',
                    style: GoogleFonts.workSans(
                      fontSize: 8.sp,
                      fontWeight: FontWeight.w700,
                      color: isDark ? kFigmaCream2.withValues(alpha: 0.6) : kFigmaCharcoalSoft,
                      letterSpacing: 0.5,
                    ),
                  ),
                  SizedBox(height: 1.h),
                  Text(
                    formatWeight(displayGrams),
                    style: GoogleFonts.workSans(
                      fontSize: 14.sp,
                      color: accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              FigmaBadge(label: healthLabel, color: healthColor),
            ],
          ),
          SizedBox(height: 12.h),
          
          // Premium Last Activity Block
          if (stock.lastConsumedAt != null || stock.lastConsumedGrams != null) ...[
            Container(
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: isDark ? kFigmaDarkElevated : kFigmaCream2,
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(color: accent.withValues(alpha: 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LAST ACTIVITY',
                    style: GoogleFonts.workSans(
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: isDark ? kFigmaCream2.withValues(alpha: 0.7) : kFigmaCharcoalSoft,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Row(
                    children: [
                      Icon(Icons.bolt_rounded, size: 16.sp, color: accent),
                      SizedBox(width: 6.w),
                      if (stock.lastConsumedAt != null)
                        Expanded(
                          child: Text(
                            formatTimestamp(stock.lastConsumedAt!.toString()),
                            style: GoogleFonts.workSans(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                              color: isDark ? kFigmaWhite : kFigmaCharcoal,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        )
                      else
                        const Spacer(),
                      if (stock.lastConsumedGrams != null)
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                          decoration: BoxDecoration(
                            border: Border.all(color: accent, width: 1.5),
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                          child: Text(
                            formatWeight(stock.lastConsumedGrams!, compact: true),
                            style: GoogleFonts.workSans(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w800,
                              color: isDark ? kFigmaWhite : kFigmaCharcoal,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ).animate().fade(duration: 350.ms).scale(begin: const Offset(0.95, 0.95));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// OopsSomethingWentWrongWidget — Unified Cloud & API Error Page
// ─────────────────────────────────────────────────────────────────────────────

class OopsSomethingWentWrongWidget extends StatelessWidget {
  final String? message;
  final VoidCallback? onRetry;

  const OopsSomethingWentWrongWidget({
    super.key,
    this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 32.h),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Glowing Warning Icon Badge
                Container(
                  width: 96.w,
                  height: 96.w,
                  decoration: BoxDecoration(
                    color: kFigmaTerracotta.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                    border: Border.all(color: kFigmaTerracotta.withValues(alpha: 0.3), width: 2.w),
                    boxShadow: [
                      BoxShadow(
                        color: kFigmaTerracotta.withValues(alpha: 0.2),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.cloud_off_rounded,
                    size: 44.sp,
                    color: kFigmaTerracotta,
                  ),
                ),
                SizedBox(height: 24.h),
                Text(
                  'Oops! Something went wrong',
                  style: GoogleFonts.fraunces(
                    fontSize: 22.sp,
                    fontWeight: FontWeight.w700,
                    color: isDark ? kFigmaWhite : kFigmaCharcoal,
                    letterSpacing: -0.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 10.h),
                Text(
                  message != null && message!.isNotEmpty
                      ? message!
                      : 'We couldn\'t fetch data from the cloud. Please check your network connection or try again.',
                  style: GoogleFonts.workSans(
                    fontSize: 13.sp,
                    color: isDark ? kFigmaCream2.withValues(alpha: 0.8) : kFigmaCharcoalSoft,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 28.h),
                if (onRetry != null)
                  ElevatedButton.icon(
                    onPressed: onRetry,
                    icon: Icon(Icons.refresh_rounded, size: 18.sp),
                    label: Text(
                      'Try Again',
                      style: GoogleFonts.workSans(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kFigmaTerracotta,
                      foregroundColor: kFigmaWhite,
                      padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      elevation: 2,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
