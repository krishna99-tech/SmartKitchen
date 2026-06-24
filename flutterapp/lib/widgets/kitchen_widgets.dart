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
    final displayGrams = liveWeightGrams ?? stock.currentGrams;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: LinearGradient(
          colors: [
            isDark ? kSurface01 : Colors.white,
            isDark ? kSurface01.withValues(alpha: 0.5) : Colors.white.withValues(alpha: 0.5),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.15),
            blurRadius: 30,
            spreadRadius: 2,
            offset: const Offset(0, 15),
          ),
        ],
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : accent.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Stack(
          children: [
            // Background abstract glow
            Positioned(
              right: -40,
              top: -40,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.15),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        width: 56, height: 56,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [accent.withValues(alpha: 0.2), accent.withValues(alpha: 0.05)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: accent.withValues(alpha: 0.3)),
                        ),
                        child: Icon(Icons.kitchen_rounded, color: accent, size: 28),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    stock.name.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.2,
                                      color: isDark ? Colors.white : Colors.black87,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (liveWeightGrams != null)
                                  const Padding(
                                    padding: EdgeInsets.only(left: 8),
                                    child: LiveDot(size: 8),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Present: ${formatWeight(displayGrams)}',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark ? Colors.white70 : Colors.black54,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // Consumed Big Numbers
                  Text(
                    'CONSUMED TODAY',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                      color: isDark ? kTextSecDark : kTextSecLight,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        formatWeight(stock.usedTodayGrams, compact: true),
                        style: TextStyle(
                          fontSize: 56,
                          fontWeight: FontWeight.w900,
                          color: accent,
                          height: 1,
                          letterSpacing: -2.0,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'vs ${formatWeight(stock.usedYesterdayGrams)} yesterday',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isDark ? kTextSecDark : kTextSecLight,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (stock.lastConsumedGrams != null && stock.lastConsumedAt != null)
                        _buildChip(
                          icon: Icons.history_rounded,
                          text: 'Last: ${formatWeight(stock.lastConsumedGrams!)} at ${formatTimestamp(stock.lastConsumedAt!.toString())}',
                          color: accent,
                        )
                      else
                        _buildChip(
                          icon: Icons.history_rounded,
                          text: 'No recent usage',
                          color: isDark ? kTextSecDark : kTextSecLight,
                        ),

                      if (stock.weeklyLimitGrams > 0)
                        _buildChip(
                          icon: Icons.track_changes_rounded,
                          text: 'Limit: ${formatWeight(stock.weeklyLimitGrams)}',
                          color: stock.healthLevel == HealthLevel.exceeded ? kHealthExceeded : kHealthGood,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChip({required IconData icon, required String text, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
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
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      clipBehavior: Clip.none,
      child: Row(
        children: [
          _StatCard(icon: Icons.today_outlined,     value: formatWeight(score.usedTodayGrams, compact: true), label: 'Today', color: kNeonViolet),
          const SizedBox(width: 12),
          _StatCard(icon: Icons.date_range_outlined, value: formatWeight(score.usedWeekGrams,  compact: true), label: 'Week', color: kNeonCyan),
          const SizedBox(width: 12),
          _StatCard(icon: Icons.restaurant_outlined, value: '${score.cookingSessionsThisMonth}', label: 'Cooking', color: const Color(0xFFEF4444)),
          const SizedBox(width: 12),
          _StatCard(icon: Icons.refresh_outlined,    value: '${score.refillsThisMonth}',          label: 'Refills', color: kHealthGood),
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

  const _StatCard({required this.icon, required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 80,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: isDark ? color.withValues(alpha: 0.05) : color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2), width: 1.0),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: isDark ? Colors.white : Colors.black)),
          const SizedBox(height: 2),
          Text(label, 
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isDark ? kTextSecDark : kTextSecLight)),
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
