import 'package:flutter/material.dart';
import '../core/theme/colors.dart';
import '../models/kitchen_models.dart';
import '../core/utils/formatters.dart';
import 'kit.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Material Stock Card — the main card on the home dashboard
// Shows BOTH inventory level (stock) AND health level (weekly usage)
// ─────────────────────────────────────────────────────────────────────────────

class MaterialStockCard extends StatelessWidget {
  final KMaterialStock stock;
  final KPrediction?   prediction;
  final int            colorIndex;
  final double?        liveWeightGrams;

  const MaterialStockCard({
    super.key,
    required this.stock,
    this.prediction,
    this.colorIndex = 0,
    this.liveWeightGrams,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = materialAccent(colorIndex);
    final invLevel  = stock.inventoryLevel;
    final hlthLevel = stock.healthLevel;

    final invColor  = _inventoryColor(invLevel);
    final hlthColor = _healthColor(hlthLevel);

    // Use live reading if available, else backend value
    final displayGrams = liveWeightGrams ?? stock.currentGrams;

    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderColor: accent.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header row ────────────────────────────────────────────────────
          Row(
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [accent, accent.withValues(alpha: 0.5)],
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.kitchen_rounded, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  stock.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Live pulse if fresh data
              if (liveWeightGrams != null)
                const Padding(
                  padding: EdgeInsets.only(left: 6),
                  child: LiveDot(),
                ),
            ],
          ),

          const SizedBox(height: 14),

          // ── Weight display ────────────────────────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                formatWeight(displayGrams, compact: true),
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: accent,
                  height: 1,
                ),
              ),
            ],
          ),

          if (stock.lastConsumedGrams != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: accent.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.history, size: 16, color: accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Last used: ${formatWeight(stock.lastConsumedGrams!)}'
                      '${stock.lastConsumedAt != null ? "  •  ${formatTimestamp(stock.lastConsumedAt!.toString())}" : ""}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                      overflow: TextOverflow.visible,
                    ),
                  ),
                ],
              ),
            ),
          ],
          
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Today: ${formatWeight(stock.usedTodayGrams)}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: isDark ? kTextSecDark : kTextSecLight,
                ),
              ),
              Text(
                'Yesterday: ${formatWeight(stock.usedYesterdayGrams)}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: isDark ? kTextSecDark : kTextSecLight,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // ── INVENTORY bar ─────────────────────────────────────────────────
          Row(
            children: [
              Icon(Icons.inventory_2_outlined, size: 13,
                  color: isDark ? kTextSecDark : kTextSecLight),
              const SizedBox(width: 4),
              Text('Stock', style: Theme.of(context).textTheme.labelSmall),
              const Spacer(),
              NeonBadge(label: _inventoryLabel(invLevel), color: invColor),
            ],
          ),
          const SizedBox(height: 4),
          KProgressBar(fraction: stock.fillFraction, color: invColor),

          // ── HEALTH bar (only if limit set) ────────────────────────────────
          if (stock.weeklyLimitGrams > 0) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.favorite_outline_rounded, size: 13,
                    color: isDark ? kTextSecDark : kTextSecLight),
                const SizedBox(width: 4),
                Text('Weekly health', style: Theme.of(context).textTheme.labelSmall),
                const Spacer(),
                NeonBadge(label: _healthLabel(hlthLevel), color: hlthColor),
              ],
            ),
            const SizedBox(height: 4),
            KProgressBar(fraction: stock.healthFraction, color: hlthColor),
            const SizedBox(height: 4),
            Text(
              '${formatWeight(stock.usedThisWeekGrams)} of ${formatWeight(stock.weeklyLimitGrams)} used',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],

          // ── Days remaining ────────────────────────────────────────────────
          if (prediction != null && prediction!.daysRemaining < 999) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.schedule_rounded, size: 13, color: kNeonCyan),
                const SizedBox(width: 4),
                Text(
                  '~${daysLabel(prediction!.daysRemaining)} remaining',
                  style: const TextStyle(
                    fontSize: 11,
                    color: kNeonCyan,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  '${formatWeight(prediction!.dailyAvgGrams)}/day',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ],

          // ── Today usage ───────────────────────────────────────────────────
          if (stock.usedTodayGrams > 0) ...[
            const SizedBox(height: 6),
            Text(
              '${todayWithDay()}: ${formatWeight(stock.usedTodayGrams)} used',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ],
      ),
    );
  }

  Color _inventoryColor(InventoryLevel l) {
    switch (l) {
      case InventoryLevel.critical: return kStockCritical;
      case InventoryLevel.low:      return kStockLow;
      case InventoryLevel.medium:   return kNeonCyan;
      case InventoryLevel.full:     return kHealthGood;
    }
  }

  String _inventoryLabel(InventoryLevel l) {
    switch (l) {
      case InventoryLevel.critical: return 'CRITICAL';
      case InventoryLevel.low:      return 'LOW';
      case InventoryLevel.medium:   return 'MEDIUM';
      case InventoryLevel.full:     return 'OK';
    }
  }

  Color _healthColor(HealthLevel l) {
    switch (l) {
      case HealthLevel.exceeded:  return kHealthExceeded;
      case HealthLevel.warning:   return kHealthWarn;
      case HealthLevel.good:      return kHealthGood;
      case HealthLevel.noLimit:   return kTextSecDark;
    }
  }

  String _healthLabel(HealthLevel l) {
    switch (l) {
      case HealthLevel.exceeded:  return 'EXCEEDED';
      case HealthLevel.warning:   return 'WARNING';
      case HealthLevel.good:      return 'GOOD';
      case HealthLevel.noLimit:   return 'NO LIMIT';
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Kitchen Score Banner
// ─────────────────────────────────────────────────────────────────────────────

class ScoreBanner extends StatelessWidget {
  final KKitchenScore score;

  const ScoreBanner({super.key, required this.score});

  @override
  Widget build(BuildContext context) {
    final (label, grad) = _scoreStyle(score.score);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: grad,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          ArcProgress(
            fraction: score.score / 100,
            size: 70,
            strokeWidth: 8,
            trackColor: Colors.white.withValues(alpha: 0.15),
            progressColors: [Colors.white, Colors.white.withValues(alpha: 0.6)],
            center: Text(
              '${score.score}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 20,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kitchen Score',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                  ),
                ),
                const SizedBox(height: 4),
                Row(children: [
                  _statPill('⚠ ${score.lowStockCount} low'),
                  const SizedBox(width: 6),
                  _statPill('🏥 ${score.limitBreachCount} over limit'),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statPill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text,
            style: const TextStyle(color: Colors.white, fontSize: 11)),
      );

  (String, LinearGradient) _scoreStyle(int s) {
    if (s >= 80) {
      return ('Excellent', kGreenGradient);
    } else if (s >= 50) {
      return ('Fair', kAmberGradient);
    } else {
      return ('Needs Attention', const LinearGradient(
        colors: [Color(0xFFEF4444), Color(0xFFBE123C)],
        begin: Alignment.topLeft, end: Alignment.bottomRight,
      ));
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Quick Stats Row
// ─────────────────────────────────────────────────────────────────────────────

class QuickStatsRow extends StatelessWidget {
  final KKitchenScore score;

  const QuickStatsRow({super.key, required this.score});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Stat(icon: Icons.today_outlined,     value: formatWeight(score.usedTodayGrams, compact: true), label: 'Today'),
        _Stat(icon: Icons.date_range_outlined, value: formatWeight(score.usedWeekGrams,  compact: true), label: 'Week'),
        _Stat(icon: Icons.restaurant_outlined, value: '${score.cookingSessionsThisMonth}', label: 'Cooking'),
        _Stat(icon: Icons.refresh_outlined,    value: '${score.refillsThisMonth}',          label: 'Refills'),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _Stat({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 20, color: cs.primary),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Activity Feed Tile
// ─────────────────────────────────────────────────────────────────────────────

class EventTile extends StatelessWidget {
  final KEvent event;
  final int colorIndex;

  const EventTile({super.key, required this.event, this.colorIndex = 0});

  @override
  Widget build(BuildContext context) {
    final accent = event.isRefill ? kNeonGreen : event.isAlert ? kNeonRed : materialAccent(colorIndex);
    final icon   = event.isRefill ? Icons.add_circle_outline : event.isAlert ? Icons.warning_amber_rounded : Icons.remove_circle_outline;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(color: accent.withValues(alpha: 0.3)),
            ),
            child: Icon(icon, color: accent, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title.isNotEmpty ? event.title : event.material,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                if (event.detail.isNotEmpty)
                  Text(event.detail,
                      style: Theme.of(context).textTheme.bodyMedium,
                      maxLines: 2),
                const SizedBox(height: 2),
                Row(children: [
                  Text(
                    formatWeight(event.amountGrams),
                    style: TextStyle(
                      fontSize: 12,
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatTimestamp(event.happenedAt.millisecondsSinceEpoch.toString()),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shopping List Tile
// ─────────────────────────────────────────────────────────────────────────────

class ShoppingTile extends StatelessWidget {
  final KShoppingItem item;

  const ShoppingTile({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final isCritical = item.urgency == 'Critical';
    final isLow      = item.urgency == 'Low';
    final color      = isCritical ? kStockCritical : isLow ? kStockLow : kHealthGood;

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      borderColor: color.withValues(alpha: 0.25),
      child: Row(
        children: [
          Container(
            width: 10, height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.material,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  '${formatWeight(item.currentGrams)} / ${formatWeight(item.targetGrams)} target',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          NeonBadge(label: item.urgency, color: color),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Notification Tile
// ─────────────────────────────────────────────────────────────────────────────

class NotifTile extends StatelessWidget {
  final KNotification notif;
  final VoidCallback onDismiss;

  const NotifTile({super.key, required this.notif, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (notif.type) {
      KNotifType.alert   => (Icons.warning_amber_rounded, kNeonRed),
      KNotifType.warning => (Icons.info_outline_rounded,  kNeonAmber),
      KNotifType.success => (Icons.check_circle_outline,  kNeonGreen),
      _                  => (Icons.notifications_outlined, kNeonCyan),
    };

    return ListTile(
      dense: true,
      leading: Icon(icon, color: color, size: 20),
      title: Text(notif.title.isEmpty ? notif.body : notif.title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      subtitle: notif.title.isEmpty
          ? null
          : Text(notif.body, style: const TextStyle(fontSize: 12)),
      trailing: IconButton(
        icon: const Icon(Icons.close, size: 16),
        onPressed: onDismiss,
      ),
    );
  }
}
