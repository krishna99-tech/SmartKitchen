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
class NoPairingScreen extends StatelessWidget {
  const NoPairingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120, height: 120,
                decoration: BoxDecoration(
                  gradient: kVioletGradient,
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                      color: kNeonViolet.withValues(alpha: 0.35),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: const Icon(Icons.kitchen_rounded, color: Colors.white, size: 60),
              ),
              const SizedBox(height: 32),
              const Text(
                'Welcome to KitchenOS',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Scan the QR code on your kitchen scale to pair it with the app.',
                style: TextStyle(
                  fontSize: 15,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              FilledButton.icon(
                onPressed: () => _openScanner(context),
                icon: const Icon(Icons.qr_code_scanner_rounded),
                label: const Text('Scan QR Code'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 54),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Your scale must be powered on and in pairing mode',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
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
