import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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
  String _range = 'day';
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
    List<String> allMaterials = [];
    
    if (store.activityAsync case AsyncData(value: final events)) {
      allMaterials = events.where((e) => !e.isPresence && e.material.isNotEmpty).map((e) => e.material).toSet().toList();
      if (events.any((e) => e.isPresence)) {
        allMaterials.insert(0, 'Presence');
      }

      List<KEvent> filtered = _filterMaterial == null
          ? events
          : _filterMaterial == 'Presence'
              ? events.where((e) => e.isPresence).toList()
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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: RefreshIndicator(
        onRefresh: () => store.loadActivity(range: _range),
        color: kFigmaTerracotta,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        child: CustomScrollView(
          slivers: [
            // Sticky Flat Header
            SliverAppBar(
              pinned: true,
              expandedHeight: 260.h,
              toolbarHeight: 64.h,
              collapsedHeight: 64.h,
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              surfaceTintColor: Colors.transparent,
              elevation: 4,
              shadowColor: Colors.black12,
              title: Text(
                'Activity Feed',
                style: GoogleFonts.fraunces(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).textTheme.headlineLarge?.color,
                  letterSpacing: -0.5,
                ),
              ),
              centerTitle: false,
              flexibleSpace: FlexibleSpaceBar(
                background: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(24.w, 80.h, 24.w, 32.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Recent material consumption and refills',
                          style: TextStyle(
                            fontSize: 14.sp,
                            color: Theme.of(context).textTheme.bodySmall?.color,
                          ),
                        ),
                        SizedBox(height: 24.h),
                        if (consumed != null && refilled != null)
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: EdgeInsets.all(16.w),
                                  decoration: BoxDecoration(
                                    color: kFigmaTerracotta.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(16.r),
                                    border: Border.all(color: kFigmaTerracotta.withValues(alpha: 0.2)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(Icons.restaurant, color: kFigmaTerracotta, size: 16.sp),
                                          SizedBox(width: 8.w),
                                          Text('Consumed', style: TextStyle(fontSize: 12.sp, color: kFigmaTerracotta, fontWeight: FontWeight.w600)),
                                        ],
                                      ),
                                      SizedBox(height: 8.h),
                                      Text(
                                        formatWeight(consumed, compact: true),
                                        style: GoogleFonts.workSans(fontWeight: FontWeight.w800, fontSize: 22.sp, color: kFigmaTerracotta),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              SizedBox(width: 16.w),
                              Expanded(
                                child: Container(
                                  padding: EdgeInsets.all(16.w),
                                  decoration: BoxDecoration(
                                    color: kFigmaSage.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(16.r),
                                    border: Border.all(color: kFigmaSage.withValues(alpha: 0.2)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(Icons.shopping_basket, color: kFigmaSage, size: 16.sp),
                                          SizedBox(width: 8.w),
                                          Text('Refilled', style: TextStyle(fontSize: 12.sp, color: kFigmaSage, fontWeight: FontWeight.w600)),
                                        ],
                                      ),
                                      SizedBox(height: 8.h),
                                      Text(
                                        formatWeight(refilled, compact: true),
                                        style: GoogleFonts.workSans(fontWeight: FontWeight.w800, fontSize: 22.sp, color: kFigmaSage),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Sticky Tabs Container
            SliverPersistentHeader(
              pinned: true,
              delegate: _StickyTabBarDelegate(
                height: allMaterials.length > 1 ? 120.h : 64.h,
                child: Container(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  padding: EdgeInsets.only(left: 24.w, right: 24.w, top: 16.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _RangePicker(
                        selected: _range,
                        onChanged: (r) {
                          setState(() => _range = r);
                          store.loadActivity(range: r);
                        },
                      ),
                      if (allMaterials.length > 1) ...[
                        SizedBox(height: 12.h),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _FilterChip(
                                label: 'All',
                                selected: _filterMaterial == null,
                                onTap: () => setState(() => _filterMaterial = null)
                              ),
                              ...allMaterials.map((m) => Padding(
                                padding: EdgeInsets.only(left: 6.w),
                                child: _FilterChip(
                                  label: m,
                                  selected: _filterMaterial == m,
                                  onTap: () => setState(() => _filterMaterial = _filterMaterial == m ? null : m),
                                ),
                              )),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // The Activity Cards Container
            SliverPadding(
              padding: EdgeInsets.only(left: 24.w, right: 24.w, top: 16.h, bottom: 64.h),
              sliver: SliverList(
                delegate: SliverChildListDelegate(_buildContent(context, store)),
              ),
            ),
          ],
        ),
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
          showIconBorder: false,
        ));
      case AsyncData(value: final events):
        // Apply material filter
        List<KEvent> filtered = _filterMaterial == null
            ? events
            : _filterMaterial == 'Presence'
                ? events.where((e) => e.isPresence).toList()
                : events.where((e) => e.material == _filterMaterial).toList();

        // Compute session groupings (newest to oldest)
        final sessionFlags = <KEvent, bool>{};
        bool currentlyInSession = false;
        for (final e in filtered) {
          if (e.isPresence) {
            final isOccupied = e.title.contains('Occupied') || e.title.contains('Entered');
            if (!isOccupied) {
              currentlyInSession = true; // Going backwards in time: 'Left' means we are entering a session
            } else {
              currentlyInSession = false; // 'Entered' means we are leaving the session
            }
            sessionFlags[e] = true; // highlight the boundary itself
          } else {
            sessionFlags[e] = currentlyInSession;
          }
        }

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
                    color: kFigmaTerracotta.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(color: kFigmaTerracotta.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    entry.key,
                    style: TextStyle(
                      color: kFigmaTerracotta,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Text(
                  '${entry.value.length} events',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: Theme.of(context).textTheme.bodySmall?.color,
                  ),
                ),
              ]),
            ),
          ]);

          // Events in this date group
          final dayEvents = entry.value;
          widgets.add(Column(
            children: dayEvents.asMap().entries.map((e) {
              return EventTile(
                event: e.value, 
                colorIndex: e.key,
                inSession: sessionFlags[e.value] ?? false,
              );
            }).toList(),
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
            color: selected ? kFigmaTerracotta : Colors.transparent,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: selected ? kFigmaTerracotta : Theme.of(context).dividerColor,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: selected ? kFigmaWhite : Theme.of(context).textTheme.bodySmall?.color,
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
                  color: active ? kFigmaTerracotta : Colors.transparent,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: active ? kFigmaTerracotta : Theme.of(context).dividerColor,
                  ),
                ),
                child: Text(o.$1,
                    style: TextStyle(
                      fontSize: 13.sp, fontWeight: FontWeight.w600,
                      color: active ? kFigmaWhite : Theme.of(context).textTheme.bodySmall?.color,
                    )),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _StickyTabBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double height;

  _StickyTabBarDelegate({required this.child, required this.height});

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _StickyTabBarDelegate oldDelegate) {
    return oldDelegate.height != height || oldDelegate.child != child;
  }
}
