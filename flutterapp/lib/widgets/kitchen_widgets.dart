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

          // ── Last Use Hero Stat ──────────────────────────────────────────
          if (stock.lastConsumedAt != null || stock.lastConsumedGrams != null) ...[
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: accent.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LAST USED',
                    style: GoogleFonts.workSans(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: accent,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        stock.lastConsumedGrams != null
                            ? formatWeight(stock.lastConsumedGrams!, compact: true)
                            : '—',
                        style: GoogleFonts.fraunces(
                          fontSize: 32.sp,
                          fontWeight: FontWeight.w700,
                          color: accent,
                          letterSpacing: -1,
                        ),
                      ),
                      if (stock.lastConsumedAt != null) ...[
                        SizedBox(width: 8.w),
                        Text(
                          formatTimestamp(stock.lastConsumedAt!.toString()),
                          style: GoogleFonts.workSans(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),
          ],

          // ── Secondary Stats ─────────────────────────────────────────────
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
                    color: isDark ? kFigmaWhite : kFigmaCharcoal,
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
                    value:
                        formatWeight(stock.usedYesterdayGrams, compact: true),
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
// ScoreBanner — Fraunces headline, terracotta arc
// ─────────────────────────────────────────────────────────────────────────────

class ScoreBanner extends StatelessWidget {
  final KKitchenScore score;

  const ScoreBanner({super.key, required this.score});

  @override
  Widget build(BuildContext context) {
    final (label, color) = _scoreStyle(score.score);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return FigmaCard(
      padding: EdgeInsets.all(20.w),
      child: Row(
        children: [
          ArcProgress(
            fraction: score.score / 100,
            size: 68,
            strokeWidth: 7,
            progressColors: [color, color.withValues(alpha: 0.65)],
            center: Text(
              '${score.score}',
              style: GoogleFonts.fraunces(
                color: isDark ? kFigmaWhite : kFigmaCharcoal,
                fontWeight: FontWeight.w700,
                fontSize: 18.sp,
              ),
            ),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kitchen Score',
                  style: GoogleFonts.workSans(
                    color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  label,
                  style: GoogleFonts.fraunces(
                    color: color,
                    fontWeight: FontWeight.w600,
                    fontSize: 20.sp,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: 6.h),
                Wrap(
                  spacing: 6.w,
                  children: [
                    FigmaBadge(
                        label: '${score.lowStockCount} low', color: kFigmaGold),
                    FigmaBadge(
                        label: '${score.limitBreachCount} over',
                        color: kFigmaDanger),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  (String, Color) _scoreStyle(int s) {
    if (s >= 80) return ('Excellent', kFigmaSage);
    if (s >= 50) return ('Fair', kFigmaGold);
    return ('Needs Attention', kFigmaDanger);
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
      if (a.type == 'consumption') cooking++;
      if (a.type == 'refill') refills++;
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
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 10.w),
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
// EventTile — warm farmhouse row
// ─────────────────────────────────────────────────────────────────────────────

class EventTile extends StatelessWidget {
  final KEvent event;
  final int colorIndex;

  const EventTile({super.key, required this.event, this.colorIndex = 0});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = event.isRefill
        ? kFigmaSage
        : event.isAlert
            ? kFigmaDanger
            : kFigmaTerracotta;
    final icon = event.isRefill
        ? Icons.shopping_basket_outlined
        : event.isAlert
            ? Icons.warning_amber_rounded
            : Icons.restaurant_outlined;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 5.h),
      child: FigmaCard(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: accent.withValues(alpha: 0.2)),
              ),
              child: Icon(icon, color: accent, size: 18.sp),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title.isNotEmpty ? event.title : event.material,
                    style: GoogleFonts.workSans(
                      fontWeight: FontWeight.w600,
                      fontSize: 14.sp,
                      color: isDark ? kFigmaWhite : kFigmaCharcoal,
                    ),
                  ),
                  if (event.detail.isNotEmpty) ...[
                    SizedBox(height: 2.h),
                    Text(
                      event.detail,
                      style: GoogleFonts.workSans(
                        color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                        fontSize: 12.sp,
                      ),
                      maxLines: 2,
                    ),
                  ],
                  SizedBox(height: 6.h),
                  Row(children: [
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        formatWeight(event.amountGrams),
                        style: GoogleFonts.workSans(
                          fontSize: 11.sp,
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      formatTimestamp(
                          event.happenedAt.millisecondsSinceEpoch.toString()),
                      style: GoogleFonts.workSans(
                        color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                        fontSize: 11.sp,
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ).animate().fade(duration: 280.ms).slideY(begin: 0.08),
    );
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

    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: FigmaCard(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 10.w,
                  height: 10.w,
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    item.material,
                    style: GoogleFonts.workSans(
                      fontWeight: FontWeight.w600,
                      fontSize: 14.sp,
                      color: isDark ? kFigmaWhite : kFigmaCharcoal,
                    ),
                  ),
                ),
                FigmaBadge(label: urgencyLabel, color: color),
              ],
            ),
            SizedBox(height: 10.h),
            KProgressBar(fraction: pct, color: color, height: 5, radius: 3),
            SizedBox(height: 6.h),
            Text(
              '${formatWeight(item.currentGrams)} of ${formatWeight(item.targetGrams)} target',
              style: GoogleFonts.workSans(
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                fontSize: 11.sp,
              ),
            ),
          ],
        ),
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
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: FigmaCard(
        padding: EdgeInsets.all(14.w),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: isDark ? kFigmaDarkElevated : kFigmaCream2,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(
                Icons.notifications_none_rounded,
                color: kFigmaTerracotta,
                size: 20.sp,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notif.title.isEmpty ? notif.body : notif.title,
                    style: GoogleFonts.workSans(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.sp,
                      color: isDark ? kFigmaWhite : kFigmaCharcoal,
                    ),
                  ),
                  if (notif.title.isNotEmpty) ...[
                    SizedBox(height: 3.h),
                    Text(
                      notif.body,
                      style: GoogleFonts.workSans(
                        fontSize: 12.sp,
                        color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            GestureDetector(
              onTap: onDismiss,
              child: Padding(
                padding: EdgeInsets.all(4.w),
                child: Icon(
                  Icons.close_rounded,
                  size: 16.sp,
                  color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
