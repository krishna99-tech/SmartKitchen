import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'dart:convert';
import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';
import '../screens/device_allocated_screen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// QR scanning bottom sheet for device pairing
class QrPairingSheet extends StatefulWidget {
  const QrPairingSheet({super.key});

  @override
  State<QrPairingSheet> createState() => _QrPairingSheetState();
}

class _QrPairingSheetState extends State<QrPairingSheet> {
  bool _scanned = false;
  bool _pairing = false;

  ({String deviceId, int sensorCount}) _parseQr(String raw) {
    try {
      // Sometimes QR codes might use single quotes or have slight JSON issues.
      // Replace single quotes with double quotes for a better chance at parsing.
      final sanitized = raw.replaceAll("'", '"');
      final j = jsonDecode(sanitized) as Map<String, dynamic>;
      final rawCount = j['dataCount'] ?? j['sensorCount'] ?? j['deviceCount'];
      final count = rawCount is num
          ? rawCount.toInt()
          : (rawCount is String ? int.tryParse(rawCount) : null) ?? 1;
      return (
        deviceId: j['deviceId'] as String? ?? raw,
        sensorCount: count,
      );
    } catch (_) {
      // Fallback: use regex to extract deviceId and count if JSON parsing totally fails
      String did = raw;
      int count = 1;
      
      final idMatch = RegExp(r'(?:deviceId|id)["\s:]+([^",}\s]+)').firstMatch(raw);
      if (idMatch != null && idMatch.groupCount >= 1) {
        did = idMatch.group(1)!;
      }
      
      final countMatch = RegExp(r'(?:dataCount|sensorCount|deviceCount)["\s:]+(\d+)').firstMatch(raw);
      if (countMatch != null && countMatch.groupCount >= 1) {
        count = int.tryParse(countMatch.group(1)!) ?? 1;
      }
      
      return (deviceId: did, sensorCount: count);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.read<KitchenStore>();

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32.r)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(
              onDetect: (capture) async {
                if (_scanned) return;
                final raw = capture.barcodes.firstOrNull?.rawValue;
                if (raw == null) return;
                _scanned = true;
                final parsed = _parseQr(raw);
                
                setState(() => _pairing = true);
                try {
                  await store.pairDevice(parsed.deviceId, parsed.sensorCount);
                  if (context.mounted) Navigator.pop(context);
                } catch (e) {
                  debugPrint("PAIRING EXCEPTION: $e");
                  if (context.mounted) {
                    final nav = Navigator.of(context);
                    debugPrint("NAVIGATOR OBTAINED");
                    if (e.toString().contains('already allocated')) {
                      debugPrint("NAVIGATING TO ALLOCATED SCREEN");
                      nav.pop();
                      nav.push(
                        MaterialPageRoute(builder: (_) => const DeviceAllocatedScreen())
                      );
                    } else {
                      debugPrint("POPPING SCANNER");
                      nav.pop();
                    }
                  }
                }
              },
            ),

            // Dark vignette overlay
            Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 0.75,
                  colors: [Colors.transparent, Colors.black.withValues(alpha: 0.75)],
                  stops: const [0.45, 1.0],
                ),
              ),
            ),
            
            if (_pairing)
              Container(
                color: Colors.black.withValues(alpha: 0.6),
                child: const Center(
                  child: CircularProgressIndicator(color: kFigmaTerracotta),
                ),
              ),

            // Scanner bracket corners
            Center(
              child: SizedBox(
                width: 240.w, height: 240.w,
                child: Stack(children: [
                  for (final (top, left) in [
                    (true, true), (true, false), (false, true), (false, false),
                  ])
                    Positioned(
                      top:    top ? 0 : null,
                      bottom: top ? null : 0,
                      left:   left ? 0 : null,
                      right:  left ? null : 0,
                      child: _Corner(top: top, left: left),
                    ),
                ]),
              ),
            ),

            // Header
            Positioned(
              top: 24.h, left: 0, right: 0,
              child: Center(
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(30.r),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Text(
                    'Scan Device QR Code',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ),

            // Close button
            Positioned(
              top: 16.h, right: 16.w,
              child: IconButton(
                icon: Icon(Icons.close, color: Colors.white, size: 24.sp),
                style: IconButton.styleFrom(backgroundColor: Colors.black45),
                onPressed: () => Navigator.pop(context),
              ),
            ),

            // Label below frame
            Positioned(
              bottom: 60.h, left: 0, right: 0,
              child: Center(
                child: Text(
                  'Point your camera at the QR on the device',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 13.sp,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Corner extends StatelessWidget {
  final bool top, left;
  const _Corner({required this.top, required this.left});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40.w, height: 40.w,
      decoration: BoxDecoration(
        border: Border(
          top:    top  ? BorderSide(color: kFigmaTerracotta, width: 3.w) : BorderSide.none,
          bottom: !top ? BorderSide(color: kFigmaTerracotta, width: 3.w) : BorderSide.none,
          left:   left ? BorderSide(color: kFigmaTerracotta, width: 3.w) : BorderSide.none,
          right: !left ? BorderSide(color: kFigmaTerracotta, width: 3.w) : BorderSide.none,
        ),
        borderRadius: BorderRadius.only(
          topLeft:     (top  && left)  ? Radius.circular(16.r) : Radius.zero,
          topRight:    (top  && !left) ? Radius.circular(16.r) : Radius.zero,
          bottomLeft:  (!top && left)  ? Radius.circular(16.r) : Radius.zero,
          bottomRight: (!top && !left) ? Radius.circular(16.r) : Radius.zero,
        ),
      ),
    );
  }
}

/// Full screen shown when no device is paired
class NoPairingScreen extends StatefulWidget {
  const NoPairingScreen({super.key});

  @override
  State<NoPairingScreen> createState() => _NoPairingScreenState();
}

class _NoPairingScreenState extends State<NoPairingScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _floatCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  )..repeat(reverse: true);

  late final Animation<double> _floatAnim = Tween<double>(begin: -8.0, end: 8.0).animate(
    CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOutSine),
  );

  @override
  void dispose() {
    _floatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                  minWidth: constraints.maxWidth,
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 32.h),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 130.w, height: 130.w,
                  decoration: BoxDecoration(
                    color: kFigmaTerracotta,
                    borderRadius: BorderRadius.circular(32.r),
                    boxShadow: [
                      BoxShadow(
                        color: kFigmaTerracotta.withValues(alpha: 0.2),
                        blurRadius: 40.r,
                        spreadRadius: 5.r,
                        offset: Offset(0, 15.h),
                      ),
                    ],
                  ),
                  child: Icon(Icons.kitchen_rounded, color: kFigmaWhite, size: 60.sp),
                ),
                SizedBox(height: 40.h),
                Text(
                  'Welcome to KitchenOS',
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 16.h),
                Text(
                  'Ready to smarten up your kitchen?\nScan the QR code on your scale to pair it.',
                  style: TextStyle(
                    fontSize: 16.sp,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 50.h),
                AnimatedBuilder(
                  animation: _floatAnim,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(0, _floatAnim.value),
                      child: child,
                    );
                  },
                  child: GestureDetector(
                    onTap: () => _openScanner(context),
                    child: Container(
                      width: 90.w,
                      height: 90.w,
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(24.r),
                        border: Border.all(color: kFigmaTerracotta.withValues(alpha: 0.4), width: 2.w),
                        boxShadow: [
                          BoxShadow(
                            color: kFigmaTerracotta.withValues(alpha: 0.2),
                            blurRadius: 25.r,
                            spreadRadius: 5.r,
                            offset: Offset(0, 10.h),
                          ),
                        ],
                      ),
                      child: Icon(Icons.qr_code_scanner_rounded, color: kFigmaTerracotta, size: 40.sp),
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  'TAP TO SCAN',
                  style: TextStyle(
                    color: kFigmaTerracotta,
                    fontWeight: FontWeight.w800,
                    fontSize: 12.sp,
                    letterSpacing: 1.5,
                  ),
                ),
                SizedBox(height: 60.h),
                Text(
                  'Ensure your scale is powered on and in pairing mode',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                    fontSize: 12.sp,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    },
  ),
),
);
}

  void _openScanner(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const QrPairingSheet(),
    );
  }
}

/// Simple placeholder shown on other tabs when no device is paired
class NotPairedWidget extends StatelessWidget {
  const NotPairedWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.link_off_rounded, size: 48.sp, color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
          SizedBox(height: 16.h),
          Text(
            'No Scale Paired',
            style: TextStyle(
              fontSize: 18.sp, 
              fontWeight: FontWeight.w700, 
              color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Go to the Home tab to pair a new device.',
            style: TextStyle(
              fontSize: 14.sp,
              color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    ),
  ),
);
}
}
