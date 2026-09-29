import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../providers/kitchen_store.dart';
import '../../core/theme/colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/kitchen_models.dart';
import '../../widgets/kit.dart';
import '../../widgets/kitchen_widgets.dart';
import '../../widgets/figma_components.dart';
import '../../widgets/pairing_widget.dart';
import '../device_setup_screen.dart';
import '../notifications_screen.dart';
import 'package:intl/intl.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  Future<void> _refresh() async {
    await context.read<KitchenStore>().refreshAll();
  }


  String _getSmartMealPrompt(List<KMaterialStock> inventory) {
    final hour = DateTime.now().hour;
    String meal = 'dinner';
    if (hour >= 5 && hour < 11) meal = 'breakfast';
    else if (hour >= 11 && hour < 15) meal = 'lunch';
    else if (hour >= 15 && hour < 18) meal = 'snacks';

    if (meal == 'breakfast') {
      return "Let's make breakfast!";
    } else if (meal == 'lunch') {
      return "How about some lunch?";
    } else if (meal == 'snacks') {
      return "Time for a quick snack!";
    } else if (meal == 'dinner') {
      return "What's the plan for dinner?";
    }

    return "What's the plan for $meal?";
  }

  // ── Time-of-day greeting ───────────────────────────────────────────────
  // Returns (salutation, icon, accent color) based on the current hour.
  (String, IconData, Color) _getTimeOfDayMeta() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      return ('Good morning', Icons.wb_sunny_rounded, kFigmaGold);
    } else if (hour >= 12 && hour < 17) {
      return ('Good afternoon', Icons.wb_sunny_outlined, kFigmaTerracotta);
    } else if (hour >= 17 && hour < 21) {
      return ('Good evening', Icons.wb_twilight_rounded, kFigmaTerraDeep);
    } else {
      return ('Good night', Icons.nights_stay_rounded, kFigmaCharcoalSoft);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<KitchenStore>();
    final device = store.activeDevice;

    // Check if device needs setup
    if (store.devicesAsync case AsyncData()) {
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
            child: Text('Error loading devices: $m\nCheck backend or network.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red)),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: kFigmaTerracotta,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        child: CustomScrollView(
          slivers: _buildBody(context, store, device),
        ),
      ),
    );
  }

  List<Widget> _buildBody(BuildContext context, KitchenStore store, KDevice? device) {
    final inventory = store.inventoryAsync is AsyncData<List<KMaterialStock>> 
        ? (store.inventoryAsync as AsyncData<List<KMaterialStock>>).value 
        : <KMaterialStock>[];

    final dayName = todayWithDay().split(' ').length > 1
        ? todayWithDay().split(' ')[1].replaceAll('(', '').replaceAll(')', '')
        : 'Today';

    final firstName =
        store.userName.isNotEmpty ? store.userName.split(' ').first : '';
    final (salutation, timeIcon, timeColor) = _getTimeOfDayMeta();
    final greetingText =
        firstName.isNotEmpty ? '$salutation, $firstName' : salutation;

    final header = SliverAppBar(
      pinned: true,
      expandedHeight: 300.h,
      toolbarHeight: 80.h,
      collapsedHeight: 80.h,
      backgroundColor: timeColor, // Solid full-width background color
      elevation: 0,
      scrolledUnderElevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.3),
      // Top row (Device selection and actions) mapped to the title property
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Logo, App Name & Device selector
          Row(
            children: [
              Container(
                width: 36.w,
                height: 36.w,
                decoration: BoxDecoration(
                  color: kFigmaWhite.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(Icons.kitchen_rounded, color: kFigmaWhite, size: 20.sp),
              ),
              SizedBox(width: 12.w),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'KitchenOS',
                    style: GoogleFonts.fraunces(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w700,
                      color: kFigmaWhite,
                      letterSpacing: -0.5,
                      height: 1.2,
                    ),
                  ),
                  if (device != null)
                    Builder(builder: (context) {
                      var list = <KDevice>[device];
                      if (store.devicesAsync case AsyncData(value: final v)) {
                        list = v;
                      }
                      if (list.length <= 1) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6.w,
                              height: 6.w,
                              decoration: BoxDecoration(
                                color: store.isHardwareOnline ? kFigmaSage : kFigmaDanger,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(color: (store.isHardwareOnline ? kFigmaSage : kFigmaDanger).withValues(alpha: 0.5), blurRadius: 4)
                                ]
                              ),
                            ),
                            SizedBox(width: 4.w),
                            Text(device.id,
                                style: GoogleFonts.workSans(
                                  fontSize: 12.sp,
                                  color: kFigmaWhite.withValues(alpha: 0.8),
                                  fontWeight: FontWeight.w600,
                                )),
                          ],
                        );
                      }
                      return PopupMenuButton<String>(
                        color: Theme.of(context).cardTheme.color,
                        offset: Offset(0, 30.h),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16.r)),
                        onSelected: (val) {
                          if (val != device.id) store.switchDevice(val);
                        },
                        itemBuilder: (context) => list
                            .map((d) => PopupMenuItem(
                                  value: d.id,
                                  child: Text(d.id,
                                      style: GoogleFonts.workSans(
                                        color: d.id == device.id
                                            ? timeColor
                                            : Theme.of(context).textTheme.bodyLarge?.color,
                                        fontWeight: d.id == device.id
                                            ? FontWeight.w800
                                            : FontWeight.w500,
                                      )),
                                ))
                            .toList(),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6.w,
                              height: 6.w,
                              decoration: BoxDecoration(
                                color: store.isHardwareOnline ? kFigmaSage : kFigmaDanger,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(color: (store.isHardwareOnline ? kFigmaSage : kFigmaDanger).withValues(alpha: 0.5), blurRadius: 4)
                                ]
                              ),
                            ),
                            SizedBox(width: 4.w),
                            Text(device.id,
                                style: GoogleFonts.workSans(
                                  fontSize: 12.sp,
                                  color: kFigmaWhite.withValues(alpha: 0.8),
                                  fontWeight: FontWeight.w600,
                                )),
                            SizedBox(width: 2.w),
                            Icon(Icons.expand_more_rounded,
                                color: kFigmaWhite.withValues(alpha: 0.8), size: 14.sp),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(Icons.qr_code_scanner_rounded, color: kFigmaWhite),
          onPressed: () => showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => const QrPairingSheet(),
          ),
        ),
        Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: Icon(Icons.notifications_none_rounded, color: kFigmaWhite),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const NotificationsScreen()),
              ),
            ),
            if (store.unreadCount > 0)
              Positioned(
                right: 8.w,
                top: 8.h,
                child: Container(
                  padding: EdgeInsets.all(4.w),
                  decoration: const BoxDecoration(
                      color: kFigmaDanger, shape: BoxShape.circle),
                  child: Text(
                    '${store.unreadCount}',
                    style: TextStyle(
                        color: kFigmaWhite,
                        fontSize: 9.sp,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(width: 8.w),
      ],
      // The hero banner background
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [timeColor, timeColor.withValues(alpha: 0.85)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.only(
                top: 80.h,
                left: 24.w,
                right: 24.w,
                bottom: 32.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Icon(timeIcon, color: kFigmaWhite.withValues(alpha: 0.9), size: 24.sp),
                      SizedBox(width: 12.w),
                      Text(
                        greetingText.toUpperCase(),
                        style: GoogleFonts.workSans(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                          color: kFigmaWhite.withValues(alpha: 0.9),
                          letterSpacing: 2.0,
                        ),
                      ),
                    ],
                  ).animate().fade(delay: 50.ms),
                  SizedBox(height: 12.h),
                  Text(
                    "IT'S ${DateFormat('EEEE').format(DateTime.now()).toUpperCase()}",
                    style: GoogleFonts.fraunces(
                      fontSize: 48.sp,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.5,
                      color: kFigmaWhite,
                      height: 1.0,
                    ),
                  ).animate().fade(delay: 150.ms).slideX(begin: -0.05),
                  SizedBox(height: 16.h),
                  Text(
                    _getSmartMealPrompt(inventory),
                    style: GoogleFonts.workSans(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w500,
                      color: kFigmaWhite.withValues(alpha: 0.9),
                    ),
                  ).animate().fade(delay: 250.ms).slideX(begin: -0.05),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final widgets = <Widget>[];


    // ── Quick Stats ────────────────────────────────────────────────────────
    
    final activity = store.activityAsync is AsyncData<List<KEvent>> 
        ? (store.activityAsync as AsyncData<List<KEvent>>).value 
        : <KEvent>[];

    if (inventory.isNotEmpty || activity.isNotEmpty) {
      widgets.addAll([
        QuickStatsRow(inventory: inventory, activity: activity),
        SizedBox(height: 16.h),
      ]);
    } else if (store.inventoryAsync is AsyncLoading) {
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
      child: const FigmaSectionHeader(title: 'Materials'),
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
        if (device == null) {
          widgets.add(EmptyState(
            icon: Icons.qr_code_scanner_rounded,
            title: 'No device paired',
            subtitle: 'Pair your KitchenOS device to start tracking.',
            onAction: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const QrPairingSheet(),
            ),
            actionLabel: 'Pair Device',
          ));
        } else {
          widgets.add(EmptyState(
            icon: Icons.kitchen_outlined,
            title: 'No materials tracked',
            subtitle: 'Configure sensor labels on your device to start tracking.',
            onAction: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DeviceSetupScreen(device: device),
                )),
            actionLabel: 'Configure',
          ));
        }

      case AsyncData(value: final list):
        final List<KPrediction> predictions;
        if (store.predictionsAsync case AsyncData(value: final p)) {
          predictions = p;
        } else {
          predictions = [];
        }
        final live = store.liveReading;
        final device = store.activeDevice;

        final bentoChildren = <Widget>[];
        for (int i = 0; i < list.length; i++) {
          final stock = list[i];
          final pred =
              predictions.where((p) => p.material == stock.name).firstOrNull;
          final liveW =
              (live != null && device != null && i < live.weights.length)
                  ? live.weights[i]
                  : null;
                  
          final width = (MediaQuery.of(context).size.width - 48.w - 16.w) / 2.01;
              
          bentoChildren.add(
            SizedBox(
              width: width,
              child: BentoMaterialCard(
                stock: stock,
                prediction: pred,
                colorIndex: i,
                liveWeightGrams: liveW,
              ),
            ),
          );
        }
        
        widgets.add(
          Wrap(
            spacing: 16.w,
            runSpacing: 16.h,
            children: bentoChildren,
          )
        );

      case AsyncError(message: final msg):
        widgets.add(EmptyState(
          icon: Icons.wifi_off_rounded,
          title: 'Could not load materials',
          subtitle: msg,
          onAction: _refresh,
        ));

      case _:
        if (device == null) {
          widgets.add(EmptyState(
            icon: Icons.qr_code_scanner_rounded,
            title: 'No device paired',
            subtitle: 'Pair a smart scale to start tracking your kitchen inventory.',
            onAction: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const QrPairingSheet(),
            ),
            actionLabel: 'Scan QR & Pair',
            onSecondaryAction: _refresh,
            secondaryActionLabel: 'Refresh',
          ));
        }
    }

    return [
      header,
      SliverPadding(
        padding: EdgeInsets.only(left: 24.w, right: 24.w, top: 16.h, bottom: 80.h),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: widgets,
          ),
        ),
      ),
    ];
  }
}
