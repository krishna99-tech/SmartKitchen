import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../widgets/pairing_widget.dart';
import '../../providers/kitchen_store.dart';
import '../../core/theme/colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/kitchen_models.dart';
import '../../widgets/kit.dart';
import '../../widgets/kitchen_widgets.dart';

/// ACTIVITY TAB — timeline of consumption/refill events from the ESP32
class ActivityTab extends StatefulWidget {
  const ActivityTab({super.key});

  @override
  State<ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends State<ActivityTab> {
  String _range = 'week';
  String? _filterMaterial;

  @override
  Widget build(BuildContext context) {
    final store  = context.watch<KitchenStore>();

    if (store.devicesAsync case AsyncData(value: final list)) {
      if (list.isEmpty) return const NotPairedWidget();
    } else if (store.devicesAsync case AsyncError()) {
      return const NotPairedWidget();
    }
    
    double? consumed;
    double? refilled;
    
    if (store.activityAsync case AsyncData(value: final events)) {
      List<KEvent> filtered = _filterMaterial == null
          ? events
          : events.where((e) => e.material == _filterMaterial).toList();
          
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      
      filtered = filtered.where((e) {
        if (_range == 'day') {
          final d = e.happenedAt;
          return d.year == todayStart.year && d.month == todayStart.month && d.day == todayStart.day;
        } else if (_range == 'week') {
          return e.happenedAt.isAfter(now.subtract(const Duration(days: 7)));
        } else if (_range == 'month') {
          return e.happenedAt.isAfter(now.subtract(const Duration(days: 30)));
        }
        return true;
      }).toList();
      
      consumed = filtered.where((e) => e.isConsumption).fold<double>(0, (s, e) => s + e.amountGrams);
      refilled = filtered.where((e) => e.isRefill).fold<double>(0, (s, e) => s + e.amountGrams);
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: () => store.loadActivity(range: _range),
            color: Theme.of(context).primaryColor,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  floating: true,
                  snap: true,
                  backgroundColor: Colors.transparent,
                  title: const Text('Activity Feed',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                  bottom: PreferredSize(
                    preferredSize: const Size.fromHeight(54),
                    child: _RangePicker(
                      selected: _range,
                      onChanged: (r) {
                        setState(() => _range = r);
                        store.loadActivity(range: r);
                      },
                    ),
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 90),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate(
                      _buildContent(context, store),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          if (consumed != null && refilled != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Row(
                children: [
                  Expanded(
                    child: GlassCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: kNeonViolet.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.restaurant, color: kNeonViolet, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Total Consumed', style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color)),
                                Text(formatWeight(consumed, compact: true), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: kNeonViolet)),
                              ],
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GlassCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: kNeonGreen.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.shopping_basket, color: kNeonGreen, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Total Refilled', style: TextStyle(fontSize: 11, color: Theme.of(context).textTheme.bodySmall?.color)),
                                Text(formatWeight(refilled, compact: true), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: kNeonGreen)),
                              ],
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildContent(BuildContext context, KitchenStore store) {
    final widgets = <Widget>[];

    switch (store.activityAsync) {
      case AsyncLoading():
        for (int i = 0; i < 6; i++) {
          widgets.addAll([
            const ShimmerBlock(height: 70, radius: 14),
            const SizedBox(height: 10),
          ]);
        }

      case AsyncData(value: final events) when events.isEmpty:
        widgets.add(const EmptyState(
          icon: Icons.timeline_outlined,
          title: 'No activity yet',
          subtitle: 'Use your kitchen scale to record consumption and refill events.',
        ));

      case AsyncData(value: final events):
        // Material filter chips
        final materials = events.map((e) => e.material).toSet().toList();
        if (materials.length > 1) {
          widgets.add(SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: 'All',
                  selected: _filterMaterial == null,
                  onTap: () => setState(() => _filterMaterial = null)
                ),
                ...materials.map((m) => Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: _FilterChip(
                    label: m,
                    selected: _filterMaterial == m,
                    onTap: () => setState(() =>
                        _filterMaterial = _filterMaterial == m ? null : m),
                  ),
                )),
              ],
            ),
          ));
          widgets.add(const SizedBox(height: 16));
        }

        // Apply material filter
        List<KEvent> filtered = _filterMaterial == null
            ? events
            : events.where((e) => e.material == _filterMaterial).toList();

        // Apply time range filter
        final now = DateTime.now();
        final todayStart = DateTime(now.year, now.month, now.day);
        
        filtered = filtered.where((e) {
          if (_range == 'day') {
            final d = e.happenedAt;
            return d.year == todayStart.year && d.month == todayStart.month && d.day == todayStart.day;
          } else if (_range == 'week') {
            return e.happenedAt.isAfter(now.subtract(const Duration(days: 7)));
          } else if (_range == 'month') {
            return e.happenedAt.isAfter(now.subtract(const Duration(days: 30)));
          }
          return true;
        }).toList();

        if (filtered.isEmpty) {
          widgets.add(Padding(
            padding: const EdgeInsets.only(top: 40),
            child: EmptyState(
              icon: Icons.history_toggle_off_rounded,
              title: 'No activity found',
              subtitle: _range == 'day' 
                  ? 'There is no activity data for today. 📉' 
                  : 'There is no activity data for this time period.',
            ),
          ));
          break; // Stop building content if there are no filtered events
        }

        // Group by date
        final Map<String, List<KEvent>> grouped = {};
        for (final e in filtered) {
          final key = _dateLabel(e.happenedAt);
          grouped.putIfAbsent(key, () => []).add(e);
        }

        for (final entry in grouped.entries) {
          // Date header
          widgets.addAll([
            Padding(
              padding: const EdgeInsets.only(bottom: 8, top: 4),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: kNeonViolet.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: kNeonViolet.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    entry.key,
                    style: const TextStyle(
                      color: kNeonViolet,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${entry.value.length} events',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ]),
            ),
          ]);

          // Events in this date group
          final dayEvents = entry.value;
          widgets.add(GlassCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: dayEvents.asMap().entries.map((e) {
                final isLast = e.key == dayEvents.length - 1;
                return Column(
                  children: [
                    EventTile(event: e.value, colorIndex: e.key),
                    if (!isLast) const Divider(height: 12),
                  ],
                );
              }).toList(),
            ),
          ));
          widgets.add(const SizedBox(height: 12));
        }

      case AsyncError(message: final msg):
        widgets.add(EmptyState(
          icon: Icons.error_outline,
          title: 'Could not load activity',
          subtitle: msg,
          onAction: () => store.loadActivity(range: _range),
        ));

      case _: {}
    }

    return widgets;
  }

  String _dateLabel(DateTime dt) {
    final now   = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day   = DateTime(dt.year, dt.month, dt.day);
    if (day == today) return todayWithDay();
    if (day == today.subtract(const Duration(days: 1))) return yesterdayWithDay();
    return shortDateWithDay(dt);
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? kNeonViolet : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? Theme.of(context).primaryColor : Theme.of(context).dividerColor,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color,
            ),
          ),
        ),
      );
}

class _RangePicker extends StatelessWidget {
  final String selected;
  final void Function(String) onChanged;

  const _RangePicker({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const opts = [('Today', 'day'), ('Week', 'week'), ('Month', 'month')];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: opts.map((o) {
          final active = selected == o.$2;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onChanged(o.$2),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: active ? kNeonViolet : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: active ? Theme.of(context).primaryColor : Theme.of(context).dividerColor,
                  ),
                ),
                child: Text(o.$1,
                    style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600,
                      color: active ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color,
                    )),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _SumStat extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label, value;

  const _SumStat({required this.icon, required this.color, required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(value,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
            Text(label, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      );
}
