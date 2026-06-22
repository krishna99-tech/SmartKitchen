import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../widgets/pairing_widget.dart';
import '../../providers/kitchen_store.dart';
import '../../core/theme/colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/kitchen_models.dart';
import '../../widgets/kit.dart';
import '../../widgets/kitchen_widgets.dart';

/// INVENTORY TAB — stock levels, refill predictions, shopping list
class InventoryTab extends StatefulWidget {
  const InventoryTab({super.key});

  @override
  State<InventoryTab> createState() => _InventoryTabState();
}

class _InventoryTabState extends State<InventoryTab>
    with SingleTickerProviderStateMixin {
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
      if (list.isEmpty) return const NoPairingScreen();
    } else if (store.devicesAsync case AsyncError()) {
      return const NoPairingScreen();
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
              backgroundColor:
                  Theme.of(context).brightness == Brightness.dark
                      ? kSurface00
                      : kLightBg,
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
              _ShoppingListView(store: store),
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
      AsyncData(value: final list) when list.isEmpty => EmptyState(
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
    final accent  = materialAccent(colorIndex);
    final invLevel = stock.inventoryLevel;
    final invColor = _invColor(invLevel);

    return GlassCard(
      borderColor: invColor.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [accent, accent.withValues(alpha: 0.5)]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.kitchen_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(stock.name,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  Text(
                    '${formatWeight(stock.currentGrams)} of ${formatWeight(stock.capacityGrams)}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            NeonBadge(label: _invLabel(invLevel), color: invColor),
          ]),

          const SizedBox(height: 12),

          // Stock progress
          KProgressBar(fraction: stock.fillFraction, color: invColor, height: 8),
          const SizedBox(height: 4),
          Text(fmtPct(stock.fillFraction * 100),
              style: TextStyle(
                  fontSize: 12, color: invColor, fontWeight: FontWeight.w700)),

          const Divider(height: 20),

          // Stats row
          Row(children: [
            _MiniStat('Used Today', formatWeight(stock.usedTodayGrams)),
            _MiniStat('This Week', formatWeight(stock.usedThisWeekGrams)),
            if (pred != null)
              _MiniStat('Days Left', daysLabel(pred!.daysRemaining)),
          ]),

          // Prediction detail
          if (pred != null && pred!.dailyAvgGrams > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: kNeonCyan.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kNeonCyan.withValues(alpha: 0.2)),
              ),
              child: Row(children: [
                const Icon(Icons.trending_down_rounded, color: kNeonCyan, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  'Using ${formatWeight(pred!.dailyAvgGrams)}/day on average. '
                  'Will run out in ~${daysLabel(pred!.daysRemaining)}.',
                  style: const TextStyle(fontSize: 12, color: kNeonCyan),
                )),
              ]),
            ),
          ],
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
  const _MiniStat(this.label, this.value);

  @override
  Widget build(BuildContext ctx) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(fontSize: 10, color: kTextSecDark)),
            Text(value,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

// ── Shopping List ─────────────────────────────────────────────────────────────

class _ShoppingListView extends StatelessWidget {
  final KitchenStore store;
  const _ShoppingListView({required this.store});

  @override
  Widget build(BuildContext context) {
    return switch (store.shoppingAsync) {
      AsyncLoading() => const Padding(
          padding: EdgeInsets.all(16),
          child: Column(children: [
            ShimmerBlock(height: 70), SizedBox(height: 12),
            ShimmerBlock(height: 70), SizedBox(height: 12),
            ShimmerBlock(height: 70),
          ]),
        ),
      AsyncData(value: final list) when list.isEmpty => EmptyState(
          icon: Icons.shopping_cart_outlined,
          title: 'Shopping list is clear!',
          subtitle: 'All materials are at good levels. Nothing to buy.',
        ),
      AsyncData(value: final list) => ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: list.length + 1,
          itemBuilder: (ctx, i) {
            if (i == 0) {
              final critical = list.where((x) => x.urgency == 'Critical').length;
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: GradientBanner(
                  title: critical > 0 ? '$critical Critical Items' : 'Shop Soon',
                  subtitle: '${list.length} items need restocking',
                  colors: critical > 0
                      ? [const Color(0xFFEF4444), const Color(0xFFDC2626)]
                      : [const Color(0xFFF59E0B), const Color(0xFFD97706)],
                ),
              );
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ShoppingTile(item: list[i - 1]),
            );
          },
        ),
      AsyncError(message: final msg) => EmptyState(
          icon: Icons.error_outline,
          title: 'Could not load shopping list',
          subtitle: msg,
        ),
      _ => const SizedBox.shrink(),
    };
  }
}
