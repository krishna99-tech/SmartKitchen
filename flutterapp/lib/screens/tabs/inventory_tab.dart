import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../widgets/pairing_widget.dart';
import '../../providers/kitchen_store.dart';
import '../../core/theme/colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/kitchen_models.dart';
import '../../widgets/kit.dart';
import '../../widgets/kitchen_widgets.dart';

import '../shopping_screen.dart';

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
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: store.refreshAll,
        color: kNeonViolet,
        backgroundColor: kSurface01,
        child: NestedScrollView(
          headerSliverBuilder: (ctx, _) => [
            SliverAppBar(
              floating: true,
              pinned: true,
              backgroundColor: Colors.transparent,
              title: const Text('Inventory',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              bottom: TabBar(
                controller: _tabCtrl,
                indicatorColor: kNeonViolet,
                labelColor: kNeonViolet,
                unselectedLabelColor: kTextSecDark,
                indicatorSize: TabBarIndicatorSize.label,
                tabs: const [
                  Tab(text: 'Stock Levels'),
                  Tab(text: 'Shopping List'),
                ],
              ),
            ),
          ],
          body: TabBarView(
            controller: _tabCtrl,
            children: [
              _StockLevelsView(store: store),
              const ShoppingScreen(isEmbedded: true),
            ],
          ),
        ),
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
      AsyncLoading() => const Padding(
          padding: EdgeInsets.all(16),
          child: DashboardSkeleton(),
        ),
      AsyncData(value: final list) when list.isEmpty => const EmptyState(
          icon: Icons.inventory_2_outlined,
          title: 'No inventory data',
          subtitle: 'Connect your kitchen scale and configure sensors.',
        ),
      AsyncData(value: final stocks) => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: stocks.length + 1, // +1 for summary header
          separatorBuilder: (_, __) => const SizedBox(height: 12),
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

    return GradientBanner(
      title: '$critical Critical, $low Low',
      subtitle: '$ok materials are adequately stocked',
      colors: critical > 0
          ? [const Color(0xFFEF4444), const Color(0xFFDC2626)]
          : low > 0
              ? [const Color(0xFFF59E0B), const Color(0xFFD97706)]
              : [const Color(0xFF10B981), const Color(0xFF059669)],
      trailing: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          '${stocks.length}\nTotal',
          textAlign: TextAlign.center,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
        ),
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

    return GlassCard(
      borderColor: invColor.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Gauge on the left
              SizedBox(
                width: 70,
                height: 70,
                child: CustomPaint(
                  painter: _CircularGaugePainter(
                    fraction: stock.fillFraction,
                    color: invColor,
                    backgroundColor: invColor.withValues(alpha: 0.1),
                  ),
                  child: Center(
                    child: Text(
                      fmtPct(stock.fillFraction * 100),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: invColor,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              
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
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        NeonBadge(label: _invLabel(invLevel), color: invColor),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatWeight(stock.currentGrams)} / ${formatWeight(stock.capacityGrams)} remaining',
                      style: TextStyle(
                        color: Theme.of(context).brightness == Brightness.dark 
                            ? Colors.white70 : kTextSecLight,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          Container(height: 1, color: invColor.withValues(alpha: 0.1)),
          const SizedBox(height: 16),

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
          // Prediction detail
          if (pred != null && pred!.dailyAvgGrams > 0) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: invColor.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: invColor.withValues(alpha: 0.1)),
              ),
              child: Row(
                children: [
                  Icon(Icons.insights_rounded, size: 16, color: invColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Avg ${formatWeight(pred!.dailyAvgGrams)}/day. Next refill ~${shortDate(DateTime.now().add(Duration(days: pred!.daysRemaining)))}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).brightness == Brightness.dark 
                            ? Colors.white70 : kTextSecLight,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ]
        ],
      ),
    );
  }

  Color _invColor(InventoryLevel l) {
    switch (l) {
      case InventoryLevel.critical: return kStockCritical;
      case InventoryLevel.low:      return kStockLow;
      case InventoryLevel.medium:   return kNeonCyan;
      case InventoryLevel.full:     return kHealthGood;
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
  Widget build(BuildContext ctx) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 12, color: kTextSecDark),
                  const SizedBox(width: 4),
                ],
                Text(label, style: const TextStyle(fontSize: 10, color: kTextSecDark)),
              ],
            ),
            const SizedBox(height: 2),
            Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (shoppingState case AsyncData(value: final list)) {
      if (list.isEmpty) return const SizedBox.shrink();

      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ShoppingScreen()),
            );
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  kNeonViolet.withValues(alpha: 0.2),
                  kNeonViolet.withValues(alpha: 0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: kNeonViolet.withValues(alpha: 0.4),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: kNeonViolet.withValues(alpha: 0.15),
                  blurRadius: 15,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: kNeonViolet.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.shopping_cart_outlined, color: kNeonViolet, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Shopping List',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: kNeonViolet,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${list.length} items running low',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white70 : kTextSecLight,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: isDark ? Colors.white30 : Colors.black26,
                  size: 16,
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

class _CircularGaugePainter extends CustomPainter {
  final double fraction;
  final Color color;
  final Color backgroundColor;

  _CircularGaugePainter({
    required this.fraction,
    required this.color,
    required this.backgroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 4; // stroke width padding
    const strokeWidth = 8.0;

    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final fgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Draw background circle (with a small gap at the bottom)
    const startAngle = 2.35619; // 135 degrees
    const sweepAngle = 4.71239; // 270 degrees
    
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      bgPaint,
    );

    // Draw foreground arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle * fraction.clamp(0.0, 1.0),
      false,
      fgPaint,
    );
    
    // Add glow effect to the foreground
    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * 2
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle * fraction.clamp(0.0, 1.0),
      false,
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularGaugePainter oldDelegate) {
    return oldDelegate.fraction != fraction || 
           oldDelegate.color != color || 
           oldDelegate.backgroundColor != backgroundColor;
  }
}

