import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/kitchen_store.dart';
import '../../core/theme/colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/kitchen_models.dart';
import '../../widgets/kit.dart';
import '../../widgets/kitchen_widgets.dart';
import '../../widgets/pairing_widget.dart';
import '../device_setup_screen.dart';
import '../notifications_screen.dart';

import 'package:flutter_screenutil/flutter_screenutil.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  Future<void> _refresh() async {
    await context.read<KitchenStore>().refreshAll();
  }

  @override
  Widget build(BuildContext context) {
    final store  = context.watch<KitchenStore>();
    final device = store.activeDevice;

    // No device → pairing screen
    if (store.devicesAsync case AsyncData(value: final list)) {
      if (list.isEmpty) return const NoPairingScreen();
      if (device != null && device.needsSetup) {
        return DeviceSetupScreen(device: device);
      }
    }

    if (store.devicesAsync case AsyncLoading()) {
      return const Scaffold(
        backgroundColor: Colors.transparent,
        body: DashboardSkeleton(),
      );
    }

    if (store.devicesAsync case AsyncError(message: final m)) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24.w),
            child: Text('Error loading devices: $m\nCheck backend or network.', textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: Theme.of(context).primaryColor,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        child: CustomScrollView(
          slivers: [
            // ── App bar ────────────────────────────────────────────────────
            SliverAppBar(
              floating: true,
              snap: true,
              backgroundColor: Colors.transparent,
              title: Row(
                children: [
                  Container(
                    width: 24.w, height: 24.w,
                    decoration: BoxDecoration(
                      gradient: kVioletGradient,
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Icon(Icons.kitchen_rounded,
                        color: Theme.of(context).textTheme.bodyLarge?.color, size: 14.sp),
                  ),
                  SizedBox(width: 8.w),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('KitchenOS',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 14.sp)),
                      if (device != null)
                        Builder(
                          builder: (context) {
                            var list = <KDevice>[device];
                            if (store.devicesAsync case AsyncData(value: final v)) {
                              list = v;
                            }
                            if (list.length <= 1) {
                              return Text(device.id, style: Theme.of(context).textTheme.labelSmall);
                            }
                            return PopupMenuButton<String>(
                              color: Theme.of(context).cardColor,
                              offset: Offset(0, 24.h),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
                              onSelected: (val) {
                                if (val != device.id) store.switchDevice(val);
                              },
                              itemBuilder: (context) => list.map((d) => PopupMenuItem(
                                value: d.id,
                                child: Text(d.id, style: TextStyle(
                                  color: d.id == device.id ? Theme.of(context).primaryColor : Theme.of(context).textTheme.bodyLarge?.color,
                                  fontWeight: d.id == device.id ? FontWeight.bold : FontWeight.normal,
                                )),
                              )).toList(),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(device.id, style: Theme.of(context).textTheme.labelSmall),
                                  SizedBox(width: 2.w),
                                  Icon(Icons.arrow_drop_down, color: Theme.of(context).textTheme.bodyMedium?.color, size: 12.sp),
                                ],
                              ),
                            );
                          }
                        ),
                    ],
                  ),
                  const Spacer(),
                  if (store.liveReading != null)
                    LiveDot(size: 6.w),
                ],
              ),
              actions: [
                  if (device != null)
                    IconButton(
                      icon: const Icon(Icons.qr_code_scanner_rounded),
                      onPressed: () => showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => const QrPairingSheet(),
                      ),
                      tooltip: 'Pair new device',
                    ),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.notifications_none_rounded),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const NotificationsScreen(),
                          ),
                        ),
                        tooltip: 'Notifications',
                      ),
                      if (store.unreadCount > 0)
                        Positioned(
                          right: 6.w,
                          top: 6.h,
                          child: Container(
                            padding: EdgeInsets.all(3.w),
                            decoration: const BoxDecoration(
                              color: kNeonRed,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${store.unreadCount}',
                              style: TextStyle(
                                color: Theme.of(context).scaffoldBackgroundColor,
                                fontSize: 8.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: _refresh,
                  ),
                ],
            ),

            SliverPadding(
              padding: EdgeInsets.all(12.w),
              sliver: SliverList(
                delegate: SliverChildListDelegate(_buildBody(context, store)),
              ),
            ),
          ],
        ),
      ),
    );
  }



  List<Widget> _buildBody(BuildContext context, KitchenStore store) {
    final widgets = <Widget>[];

    // ── Big Day Name ───────────────────────────────────────────────────────
    final dayName = todayWithDay().split(' ').length > 1 
        ? todayWithDay().split(' ')[1].replaceAll('(', '').replaceAll(')', '') 
        : 'Today';
    
    final firstName = store.userName.isNotEmpty ? store.userName.split(' ').first : '';
    final greetingText = firstName.isNotEmpty ? 'Hey $firstName! it\'s' : 'Hey! it\'s';
        
    widgets.add(Padding(
      padding: EdgeInsets.only(bottom: 16.h, top: 2.h),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              kNeonCyan.withValues(alpha: 0.15),
              kNeonCyan.withValues(alpha: 0.02),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: kNeonCyan.withValues(alpha: 0.3),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: kNeonCyan.withValues(alpha: 0.1),
              blurRadius: 10.r,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greetingText,
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).brightness == Brightness.dark 
                        ? kTextSecDark 
                        : kTextSecLight,
                    letterSpacing: -0.5,
                  ),
                ),
                SizedBox(height: 1.h),
                Text(
                  dayName,
                  style: TextStyle(
                    fontSize: 36.sp,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.5,
                    color: kNeonCyan,
                    height: 1.1,
                  ),
                ),
              ],
            ),
            Container(
              padding: EdgeInsets.all(8.w),
              decoration: BoxDecoration(
                color: kNeonCyan.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.calendar_month_rounded, 
                color: kNeonCyan, 
                size: 24.sp,
              ),
            ),
          ],
        ),
      ),
    ));


    // ── Kitchen Metrics ────────────────────────────────────────────────────
    if (store.scoreAsync case AsyncData(value: final score)) {
      widgets.addAll([
        QuickStatsRow(score: score),
        SizedBox(height: 16.h),
      ]);
    } else if (store.scoreAsync case AsyncLoading()) {
      widgets.addAll([
        ShimmerBlock(height: 56.h, radius: 12.r),
        SizedBox(height: 16.h),
      ]);
    }

    // ── Live reading timestamp ─────────────────────────────────────────────
    if (store.liveReading != null) {
      widgets.add(Padding(
        padding: EdgeInsets.only(bottom: 8.h),
        child: Row(children: [
          LiveDot(size: 5.w),
          SizedBox(width: 4.w),
          Text(
            'Live  ·  Last update: ${formatTimestamp(store.liveReading!.receivedAt.millisecondsSinceEpoch.toString())}',
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ]),
      ));
    }

    // ── Section header ─────────────────────────────────────────────────────
    widgets.add(Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Text('Materials',
          style: Theme.of(context).textTheme.titleLarge),
    ));

    // ── Material cards ─────────────────────────────────────────────────────
    switch (store.inventoryAsync) {
      case AsyncLoading():
        widgets.addAll([
          ShimmerBlock(height: 130.h, radius: 16.r),
          SizedBox(height: 8.h),
          ShimmerBlock(height: 130.h, radius: 16.r),
        ]);

      case AsyncData(value: final list) when list.isEmpty:
        widgets.add(EmptyState(
          icon: Icons.kitchen_outlined,
          title: 'No materials tracked',
          subtitle: 'Configure sensor labels on your device to start tracking.',
          onAction: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => DeviceSetupScreen(device: store.activeDevice!),
          )),
          actionLabel: 'Configure',
        ));

      case AsyncData(value: final list):
        final List<KPrediction> predictions;
        if (store.predictionsAsync case AsyncData(value: final p)) {
          predictions = p;
        } else {
          predictions = [];
        }
        final live = store.liveReading;
        final device = store.activeDevice;

        for (int i = 0; i < list.length; i++) {
          final stock = list[i];
          final pred = predictions.where((p) => p.material == stock.name).firstOrNull;
          final liveW = (live != null && device != null && i < live.weights.length)
              ? live.weights[i]
              : null;
          widgets.addAll([
            MaterialStockCard(
              stock: stock,
              prediction: pred,
              colorIndex: i,
              liveWeightGrams: liveW,
            ),
            SizedBox(height: 8.h),
          ]);
        }

      case AsyncError(message: final msg):
        widgets.add(EmptyState(
          icon: Icons.wifi_off_rounded,
          title: 'Could not load materials',
          subtitle: msg,
          onAction: _refresh,
        ));

      case _: {}
    }

    return widgets;
  }
}

