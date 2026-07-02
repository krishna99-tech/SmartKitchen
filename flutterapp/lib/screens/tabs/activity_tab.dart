import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../widgets/pairing_widget.dart';
import '../../providers/kitchen_store.dart';
import '../../core/theme/colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/kitchen_models.dart';
import '../../widgets/kit.dart';
import '../../widgets/kitchen_widgets.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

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
                    preferredSize: Size.fromHeight(54.h),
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
                  padding: EdgeInsets.only(left: 16.w, right: 16.w, top: 16.h, bottom: 90.h),
                  sliver: Builder(builder: (context) {
                    final contentWidgets = _buildContent(context, store);
                    return SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => contentWidgets[index],
                        childCount: contentWidgets.length,
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          
          if (consumed != null && refilled != null)
            Positioned(
              left: 16.w,
              right: 16.w,
              bottom: 16.h,
              child: Row(
                children: [
                  Expanded(
                    child: GlassCard(
                      padding: EdgeInsets.all(12.w),
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8.w),
                            decoration: BoxDecoration(
                              color: kNeonViolet.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.restaurant, color: kNeonViolet, size: 20.sp),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Total Consumed', style: TextStyle(fontSize: 11.sp, color: Theme.of(context).textTheme.bodySmall?.color)),
                                Text(formatWeight(consumed, compact: true), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16.sp, color: kNeonViolet)),
                              ],
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: GlassCard(
                      padding: EdgeInsets.all(12.w),
                      child: Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8.w),
                            decoration: BoxDecoration(
                              color: kNeonGreen.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.shopping_basket, color: kNeonGreen, size: 20.sp),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Total Refilled', style: TextStyle(fontSize: 11.sp, color: Theme.of(context).textTheme.bodySmall?.color)),
                                Text(formatWeight(refilled, compact: true), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16.sp, color: kNeonGreen)),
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
            ShimmerBlock(height: 70.h, radius: 14.r),
            SizedBox(height: 10.h),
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
                  padding: EdgeInsets.only(left: 6.w),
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
          widgets.add(SizedBox(height: 16.h));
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
            padding: EdgeInsets.only(top: 40.h),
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
              padding: EdgeInsets.only(bottom: 8.h, top: 4.h),
              child: Row(children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: kNeonViolet.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(color: kNeonViolet.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    entry.key,
                    style: TextStyle(
                      color: kNeonViolet,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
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
            padding: EdgeInsets.all(12.w),
            child: Column(
              children: dayEvents.asMap().entries.map((e) {
                final isLast = e.key == dayEvents.length - 1;
                return Column(
                  children: [
                    EventTile(event: e.value, colorIndex: e.key),
                    if (!isLast) Divider(height: 12.h),
                  ],
                );
              }).toList(),
            ),
          ));
          widgets.add(SizedBox(height: 12.h));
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
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 7.h),
          decoration: BoxDecoration(
            color: selected ? kNeonViolet : Colors.transparent,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: selected ? Theme.of(context).primaryColor : Theme.of(context).dividerColor,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.sp,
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
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
      child: Row(
        children: opts.map((o) {
          final active = selected == o.$2;
          return Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: GestureDetector(
              onTap: () => onChanged(o.$2),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: active ? kNeonViolet : Colors.transparent,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: active ? Theme.of(context).primaryColor : Theme.of(context).dividerColor,
                  ),
                ),
                child: Text(o.$1,
                    style: TextStyle(
                      fontSize: 13.sp, fontWeight: FontWeight.w600,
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

