import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'dart:convert';
import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';

/// QR scanning bottom sheet for device pairing
class QrPairingSheet extends StatefulWidget {
  const QrPairingSheet({super.key});

  @override
  State<QrPairingSheet> createState() => _QrPairingSheetState();
}

class _QrPairingSheetState extends State<QrPairingSheet> {
  bool _scanned = false;

  ({String deviceId, int sensorCount}) _parseQr(String raw) {
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return (
        deviceId: j['deviceId'] as String? ?? raw,
        sensorCount: (j['dataCount'] as num?)?.toInt() ?? 1,
      );
    } catch (_) {
      return (deviceId: raw, sensorCount: 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.read<KitchenStore>();

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(
              onDetect: (capture) {
                if (_scanned) return;
                final raw = capture.barcodes.firstOrNull?.rawValue;
                if (raw == null) return;
                _scanned = true;
                final parsed = _parseQr(raw);
                Navigator.pop(context);
                store.pairDevice(parsed.deviceId, parsed.sensorCount);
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

            // Scanner bracket corners
            Center(
              child: SizedBox(
                width: 240, height: 240,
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
              top: 24, left: 0, right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Text(
                    'Scan Device QR Code',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ),

            // Close button
            Positioned(
              top: 16, right: 16,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                style: IconButton.styleFrom(backgroundColor: Colors.black45),
                onPressed: () => Navigator.pop(context),
              ),
            ),

            // Label below frame
            Positioned(
              bottom: 60, left: 0, right: 0,
              child: Center(
                child: Text(
                  'Point your camera at the QR on the device',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 13,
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
      width: 40, height: 40,
      decoration: BoxDecoration(
        border: Border(
          top:    top  ? const BorderSide(color: kNeonCyan, width: 3) : BorderSide.none,
          bottom: !top ? const BorderSide(color: kNeonCyan, width: 3) : BorderSide.none,
          left:   left ? const BorderSide(color: kNeonCyan, width: 3) : BorderSide.none,
          right: !left ? const BorderSide(color: kNeonCyan, width: 3) : BorderSide.none,
        ),
        borderRadius: BorderRadius.only(
          topLeft:     (top  && left)  ? const Radius.circular(16) : Radius.zero,
          topRight:    (top  && !left) ? const Radius.circular(16) : Radius.zero,
          bottomLeft:  (!top && left)  ? const Radius.circular(16) : Radius.zero,
          bottomRight: (!top && !left) ? const Radius.circular(16) : Radius.zero,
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
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 130, height: 130,
                  decoration: BoxDecoration(
                    gradient: kVioletGradient,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: kNeonViolet.withValues(alpha: 0.4),
                        blurRadius: 40,
                        spreadRadius: 5,
                        offset: const Offset(0, 15),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.kitchen_rounded, color: Colors.white, size: 60),
                ),
                const SizedBox(height: 40),
                const Text(
                  'Welcome to KitchenOS',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -0.5),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  'Ready to smarten up your kitchen?\nScan the QR code on your scale to pair it.',
                  style: TextStyle(
                    fontSize: 16,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 50),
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
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: kNeonCyan.withValues(alpha: 0.4), width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: kNeonCyan.withValues(alpha: 0.2),
                            blurRadius: 25,
                            spreadRadius: 5,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.qr_code_scanner_rounded, color: kNeonCyan, size: 40),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'TAP TO SCAN',
                  style: TextStyle(
                    color: kNeonCyan,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 60),
                Text(
                  'Ensure your scale is powered on and in pairing mode',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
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
          Icon(Icons.link_off_rounded, size: 48, color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
          const SizedBox(height: 16),
          Text(
            'No Scale Paired',
            style: TextStyle(
              fontSize: 18, 
              fontWeight: FontWeight.w700, 
              color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Go to the Home tab to pair a new device.',
            style: TextStyle(
              fontSize: 14,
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
