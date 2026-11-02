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
      if (store.inventoryAsync case AsyncData(value: final inv)) {
        for (final m in inv) {
          if (!allMaterials.contains(m.name)) {
            allMaterials.add(m.name);
          }
        }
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
            // Sticky Flat Header (Concept 2: Typographic Editorial Headline)
            SliverAppBar(
              pinned: true,
              expandedHeight: 180.h,
              toolbarHeight: 64.h,
              collapsedHeight: 64.h,
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 4,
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
                    padding: EdgeInsets.fromLTRB(24.w, 76.h, 24.w, 16.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _filterMaterial == 'Presence'
                              ? 'Recent hardware occupancy and sensor events'
                              : 'Recent material consumption and refills',
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: Theme.of(context).textTheme.bodySmall?.color,
                          ),
                        ),
                        if (consumed != null && refilled != null && _filterMaterial != 'Presence') ...[
                          SizedBox(height: 14.h),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              // Consumed (Hero Typographic Metric)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.arrow_downward_rounded, size: 13.sp, color: kFigmaTerracotta),
                                      SizedBox(width: 3.w),
                                      Text(
                                        'CONSUMED',
                                        style: GoogleFonts.workSans(
                                          fontSize: 10.sp,
                                          fontWeight: FontWeight.w800,
                                          color: kFigmaTerracotta,
                                          letterSpacing: 1.0,
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 3.h),
                                  Text(
                                    formatWeight(consumed, compact: true),
                                    style: GoogleFonts.fraunces(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 22.sp,
                                      color: kFigmaTerracotta,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(width: 20.w),
                              // Vertical divider
                              Container(
                                width: 1.w,
                                height: 32.h,
                                color: Theme.of(context).dividerColor.withValues(alpha: 0.15),
                              ),
                              SizedBox(width: 20.w),
                              // Refilled (Hero Typographic Metric)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.arrow_upward_rounded, size: 13.sp, color: kFigmaSage),
                                      SizedBox(width: 3.w),
                                      Text(
                                        'REFILLED',
                                        style: GoogleFonts.workSans(
                                          fontSize: 10.sp,
                                          fontWeight: FontWeight.w800,
                                          color: kFigmaSage,
                                          letterSpacing: 1.0,
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 3.h),
                                  Text(
                                    formatWeight(refilled, compact: true),
                                    style: GoogleFonts.fraunces(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 22.sp,
                                      color: kFigmaSage,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              // Net Delta Badge
                              Builder(
                                builder: (context) {
                                  final net = refilled! - consumed!;
                                  final isPositive = net >= 0;
                                  return Container(
                                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                                    decoration: BoxDecoration(
                                      color: (isPositive ? kFigmaSage : kFigmaTerracotta).withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10.r),
                                    ),
                                    child: Text(
                                      'Net ${isPositive ? '+' : ''}${formatWeight(net, compact: true)}',
                                      style: GoogleFonts.workSans(
                                        fontSize: 11.sp,
                                        fontWeight: FontWeight.w700,
                                        color: isPositive ? kFigmaSage : kFigmaTerracotta,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Sticky Single-Row Control Bar (Unified Horizontal Filter Rail)
            SliverPersistentHeader(
              key: const ValueKey('activity_tab_sticky_header'),
              pinned: true,
              delegate: _StickyTabBarDelegate(
                height: 48.h,
                child: Container(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Row(
                    children: [
                      // Range Dropdown Selector [ 📅 Today ▾ ]
                      _RangeDropdownPill(
                        selected: _range,
                        onChanged: (r) {
                          setState(() => _range = r);
                          store.loadActivity(range: r);
                        },
                      ),
                      SizedBox(width: 10.w),
                      // Subtle vertical hairline separator
                      Container(
                        width: 1.w,
                        height: 20.h,
                        color: Theme.of(context).dividerColor.withValues(alpha: 0.15),
                      ),
                      SizedBox(width: 10.w),
                      // 1-Tap Material Filter Chips
                      Expanded(
                        child: ExcludeSemantics(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            child: Row(
                              children: [
                                _InlineFilterChip(
                                  label: 'All Materials',
                                  icon: Icons.clear_all_rounded,
                                  isSelected: _filterMaterial == null,
                                  onTap: () => setState(() => _filterMaterial = null),
                                ),
                                ...allMaterials.map(
                                  (m) => Padding(
                                    padding: EdgeInsets.only(left: 6.w),
                                    child: _InlineFilterChip(
                                      label: m,
                                      icon: m == 'Presence' ? Icons.motion_photos_on_rounded : null,
                                      isSelected: _filterMaterial == m,
                                      onTap: () => setState(() => _filterMaterial = (_filterMaterial == m ? null : m)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // The Activity Cards Container
            SliverPadding(
              padding: EdgeInsets.only(left: 24.w, right: 24.w, top: 16.h, bottom: 64.h),
              sliver: SliverToBoxAdapter(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  layoutBuilder: (currentChild, previousChildren) {
                    return Stack(
                      alignment: Alignment.topCenter,
                      children: <Widget>[
                        ...previousChildren,
                        if (currentChild != null) currentChild,
                      ],
                    );
                  },
                  child: Column(
                    key: ValueKey('activity_$_range$_filterMaterial${store.activityAsync.hashCode}'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _buildContent(context, store),
                  ),
                ),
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
            ? events.toList()
            : _filterMaterial == 'Presence'
                ? events.where((e) => e.isPresence).toList()
                : events.where((e) => e.material == _filterMaterial).toList();

        // Compute session groupings (newest to oldest)
        final sessionFlags = <KEvent, bool>{};
        bool currentlyInSession = false;
        for (final e in filtered) {
          if (e.isPresence) {
            final isOccupied = e.isOccupied;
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
          final isFilteredByMaterial = _filterMaterial != null;
          final isRangeDay = _range == 'day';
          widgets.add(Padding(
            padding: EdgeInsets.only(top: 40.h),
            child: EmptyState(
              icon: Icons.history_toggle_off_rounded,
              title: 'No activity found',
              subtitle: isFilteredByMaterial
                  ? 'No events found for "$_filterMaterial" in this period.'
                  : (isRangeDay
                      ? 'No events recorded today.'
                      : 'There is no activity data for this time period.'),
              showIconBorder: false,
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
            children: _buildDayTimeline(dayEvents, sessionFlags),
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

  List<Widget> _buildDayTimeline(List<KEvent> dayEvents, Map<KEvent, bool> sessionFlags) {
    final widgets = <Widget>[];
    final consumedPresenceEvents = <KEvent>{};

    for (int i = 0; i < dayEvents.length; i++) {
      final e = dayEvents[i];

      if (consumedPresenceEvents.contains(e)) {
        continue; // Already paired as the start boundary of a completed session
      }

      if (e.isPresence) {
        if (!e.isOccupied) {
          // Vacated / Exit event (since dayEvents is newest-to-oldest, this is session end)
          // Look ahead for corresponding entry event (which is older in time, at j > i)
          KEvent? entryEvent;
          int itemCount = 0;
          final sessionItems = <KEvent>[];
          for (int j = i + 1; j < dayEvents.length; j++) {
            final older = dayEvents[j];
            if (older.isPresence) {
              if (older.isOccupied) {
                entryEvent = older;
                consumedPresenceEvents.add(older);
              }
              break; // Reached session start boundary
            } else {
              itemCount++;
              sessionItems.add(older);
            }
          }

          if (entryEvent != null) {
            widgets.add(KitchenSessionTile(
              startTime: entryEvent.happenedAt,
              endTime: e.happenedAt,
              isOngoing: false,
              itemCount: itemCount,
              items: sessionItems,
            ));
          } else {
            // Standalone exit event without a logged entry
            widgets.add(KitchenSessionTile(
              startTime: e.happenedAt,
              endTime: e.happenedAt,
              isOngoing: false,
              itemCount: 0,
              items: const [],
            ));
          }
        } else {
          // Entry event that was not paired with an exit event above -> Live ongoing session!
          int itemCount = 0;
          final ongoingItems = <KEvent>[];
          for (int j = 0; j < i; j++) {
            final newer = dayEvents[j];
            if (!newer.isPresence) {
              itemCount++;
              ongoingItems.add(newer);
            }
          }

          widgets.add(KitchenSessionTile(
            startTime: e.happenedAt,
            isOngoing: true,
            itemCount: itemCount,
            items: ongoingItems,
          ));
        }
      } else {
        // Normal consumption / refill / alert event
        widgets.add(EventTile(
          event: e,
          colorIndex: i,
          inSession: sessionFlags[e] ?? false,
        ));
      }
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

class _RangeDropdownPill extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  const _RangeDropdownPill({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const labelMap = {'day': 'Today', 'week': 'Week', 'month': 'Month'};
    final label = labelMap[selected] ?? 'Today';

    return Theme(
      data: Theme.of(context).copyWith(
        splashColor: kFigmaTerracotta.withValues(alpha: 0.1),
        highlightColor: Colors.transparent,
      ),
      child: PopupMenuButton<String>(
        initialValue: selected,
        tooltip: 'Select time range',
        color: isDark ? const Color(0xFF1E2124) : kFigmaWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 10,
        offset: Offset(0, 38.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
          side: BorderSide(
            color: isDark ? kFigmaWhite.withValues(alpha: 0.12) : kFigmaCharcoal.withValues(alpha: 0.08),
            width: 1,
          ),
        ),
        onSelected: onChanged,
        itemBuilder: (context) => [
          _buildItem(
            title: 'Today',
            subtitle: 'Last 24 hours',
            val: 'day',
            icon: Icons.today_rounded,
            isDark: isDark,
          ),
          _buildItem(
            title: 'This Week',
            subtitle: 'Past 7 days',
            val: 'week',
            icon: Icons.date_range_rounded,
            isDark: isDark,
          ),
          _buildItem(
            title: 'This Month',
            subtitle: 'Past 30 days',
            val: 'month',
            icon: Icons.calendar_month_rounded,
            isDark: isDark,
          ),
        ],
        child: Container(
          height: 32.h,
          padding: EdgeInsets.symmetric(horizontal: 10.w),
          decoration: BoxDecoration(
            color: isDark
                ? kFigmaDarkElevated.withValues(alpha: 0.9)
                : kFigmaTerracotta.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(
              color: isDark
                  ? kFigmaTerracotta.withValues(alpha: 0.4)
                  : kFigmaTerracotta.withValues(alpha: 0.25),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.calendar_today_rounded, size: 12.sp, color: kFigmaTerracotta),
              SizedBox(width: 5.w),
              Text(
                label,
                style: GoogleFonts.workSans(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: isDark ? kFigmaCream2 : kFigmaTerracotta,
                ),
              ),
              SizedBox(width: 3.w),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 15.sp,
                color: isDark ? kFigmaCream2.withValues(alpha: 0.7) : kFigmaTerracotta,
              ),
            ],
          ),
        ),
      ),
    );
  }

  PopupMenuItem<String> _buildItem({
    required String title,
    required String subtitle,
    required String val,
    required IconData icon,
    required bool isDark,
  }) {
    final isSel = selected == val;
    return PopupMenuItem<String>(
      value: val,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: isSel
              ? kFigmaTerracotta.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Row(
          children: [
            Container(
              width: 28.w,
              height: 28.w,
              decoration: BoxDecoration(
                color: isSel
                    ? kFigmaTerracotta.withValues(alpha: 0.2)
                    : (isDark ? kFigmaWhite.withValues(alpha: 0.05) : kFigmaCharcoal.withValues(alpha: 0.05)),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 15.sp,
                color: isSel ? kFigmaTerracotta : (isDark ? kFigmaCream2.withValues(alpha: 0.7) : kFigmaCharcoalSoft),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.workSans(
                      fontSize: 12.5.sp,
                      fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                      color: isSel ? kFigmaTerracotta : (isDark ? kFigmaWhite : kFigmaCharcoal),
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.workSans(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w400,
                      color: isDark ? kFigmaCream2.withValues(alpha: 0.5) : kFigmaCharcoalSoft.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
            if (isSel) ...[
              SizedBox(width: 8.w),
              Icon(
                Icons.check_circle_rounded,
                size: 16.sp,
                color: kFigmaTerracotta,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InlineFilterChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _InlineFilterChip({
    required this.label,
    this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        splashColor: kFigmaTerracotta.withValues(alpha: 0.2),
        highlightColor: kFigmaTerracotta.withValues(alpha: 0.1),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
          decoration: BoxDecoration(
            color: isSelected
                ? kFigmaTerracotta
                : (isDark ? kFigmaDarkElevated : kFigmaCream.withValues(alpha: 0.5)),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: isSelected
                  ? kFigmaTerracotta
                  : (isDark ? kFigmaWhite.withValues(alpha: 0.08) : kFigmaCharcoal.withValues(alpha: 0.08)),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 13.sp,
                  color: isSelected
                      ? kFigmaWhite
                      : (isDark ? kFigmaCream2.withValues(alpha: 0.7) : kFigmaCharcoalSoft),
                ),
                SizedBox(width: 4.w),
              ],
              Text(
                label,
                style: GoogleFonts.workSans(
                  fontSize: 12.sp,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected
                      ? kFigmaWhite
                      : (isDark ? kFigmaCream2.withValues(alpha: 0.8) : kFigmaCharcoalSoft),
                ),
              ),
            ],
          ),
        ),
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
    return SizedBox(
      height: height,
      child: ExcludeSemantics(
        child: child,
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _StickyTabBarDelegate oldDelegate) {
    return oldDelegate.height != height || oldDelegate.child != child;
  }
}
