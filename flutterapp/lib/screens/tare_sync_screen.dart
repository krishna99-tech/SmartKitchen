import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';
import '../models/kitchen_models.dart';
import '../widgets/figma_components.dart';
import 'calibration_screen.dart';

class TareSyncScreen extends StatefulWidget {
  final KDevice device;
  final int? previouslyConfiguredCount;
  const TareSyncScreen({
    super.key,
    required this.device,
    this.previouslyConfiguredCount,
  });

  @override
  State<TareSyncScreen> createState() => _TareSyncScreenState();
}

class _TareSyncScreenState extends State<TareSyncScreen> {
  int? _syncingIndex;

  Future<bool?> _showTareConfirmationSheet(BuildContext context, String materialName) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: isDark ? kFigmaDarkBg : kFigmaWhite,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? kFigmaWhite.withValues(alpha: 0.2) : kFigmaLine,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: kFigmaTerracotta.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.scale_rounded, color: kFigmaTerracotta, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Empty Container Required',
                        style: GoogleFonts.fraunces(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: isDark ? kFigmaWhite : kFigmaCharcoal,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Targeting: $materialName',
                        style: GoogleFonts.workSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: kFigmaTerracotta,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Please ensure the scale platform for "$materialName" is completely empty (or has only your empty container placed on top), then confirm to zero the weight.',
              style: GoogleFonts.workSans(
                fontSize: 15,
                height: 1.4,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
              ),
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(ctx, false),
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: isDark ? kFigmaWhite.withValues(alpha: 0.08) : kFigmaCream2,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Text(
                          'CANCEL',
                          style: GoogleFonts.workSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isDark ? kFigmaWhite : kFigmaCharcoal,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(ctx, true),
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: kFigmaTerracotta,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: kFigmaTerracotta.withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          'CONFIRM & TARE',
                          style: GoogleFonts.workSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: kFigmaWhite,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSync(int sensorIndex, String materialName) async {
    final store = context.read<KitchenStore>();
    
    // Step 1: Send tare_start to wake up OLED with prompt
    await store.tareStartDevice(widget.device.id, sensorIndex);

    // Step 2: Show bottom sheet dialog in app to confirm
    if (!mounted) return;
    final confirm = await _showTareConfirmationSheet(context, materialName);

    if (confirm != true) {
      await store.tareCancelDevice(widget.device.id);
      return;
    }

    if (mounted) setState(() => _syncingIndex = sensorIndex);
    
    // Step 3: Send actual tare command
    debugPrint('====== [KITCHEN OS] SENDING TARE CMD FOR SENSOR: $sensorIndex ======');
    await store.tareDevice(widget.device.id, sensorIndex);
    
    if (mounted) {
      setState(() => _syncingIndex = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: kFigmaWhite, size: 20),
              const SizedBox(width: 12),
              Text(
                'Tare command sent for $materialName!',
                style: GoogleFonts.workSans(fontWeight: FontWeight.w600, color: kFigmaWhite),
              ),
            ],
          ),
          backgroundColor: kFigmaSage,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? kFigmaDarkBg : kFigmaWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Zero Scale & Tare',
          style: GoogleFonts.fraunces(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: isDark ? kFigmaWhite : kFigmaCharcoal,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: kFigmaSage.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kFigmaSage.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: kFigmaSage,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  widget.device.name.toUpperCase(),
                  style: GoogleFonts.workSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: kFigmaSage,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              margin: const EdgeInsets.only(left: 8, right: 16),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isDark
                    ? kFigmaWhite.withValues(alpha: 0.1)
                    : kFigmaWhite,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDark
                      ? kFigmaWhite.withValues(alpha: 0.15)
                      : kFigmaLine,
                ),
                boxShadow: [
                  BoxShadow(
                    color: kFigmaCharcoal.withValues(alpha: isDark ? 0.25 : 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(
                Icons.close_rounded,
                size: 20,
                color: isDark ? kFigmaWhite : kFigmaCharcoal,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 12),
              
              // ── Hero Animated Illustration Card ─────────────────────────
              Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: kFigmaTerracotta.withValues(alpha: 0.08),
                      ),
                    ).animate(onPlay: (controller) => controller.repeat(reverse: true))
                     .scale(begin: const Offset(0.9, 0.9), end: const Offset(1.1, 1.1), duration: 1500.ms),
                    Container(
                      width: 105,
                      height: 105,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: kFigmaTerracotta.withValues(alpha: 0.15),
                      ),
                    ),
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: kFigmaTerracotta,
                        boxShadow: [
                          BoxShadow(
                            color: kFigmaTerracotta.withValues(alpha: 0.35),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.scale_rounded,
                        size: 36,
                        color: kFigmaWhite,
                      ),
                    ),
                  ],
                ),
              ).animate().fade(duration: 400.ms).scale(begin: const Offset(0.85, 0.85)),

              const SizedBox(height: 28),

              Text(
                'Tare Load Cell Sensors',
                textAlign: TextAlign.center,
                style: GoogleFonts.fraunces(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                  letterSpacing: -0.5,
                ),
              ).animate().fade(delay: 150.ms, duration: 300.ms).slideY(begin: 0.1),

              const SizedBox(height: 8),

              Text(
                'Place an empty container on the scale platform or clear all items before triggering a zero-point tare command.',
                textAlign: TextAlign.center,
                style: GoogleFonts.workSans(
                  fontSize: 14,
                  height: 1.4,
                  color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                ),
              ).animate().fade(delay: 200.ms, duration: 300.ms).slideY(begin: 0.1),

              const SizedBox(height: 36),

              // ── Sensors Tare Control Cards ──────────────────────────────
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'AVAILABLE SCALE CHANNELS',
                  style: GoogleFonts.workSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              if (widget.device.sensors.isEmpty)
                _buildSensorTareCard(
                  sensorIndex: 0,
                  materialName: 'Default Scale Container',
                  isDark: isDark,
                  onTare: () => _handleSync(0, 'Default Scale Container'),
                ).animate().fade(delay: 250.ms, duration: 300.ms).slideY(begin: 0.1)
              else
                ...widget.device.sensors.asMap().entries.map((e) {
                  final sensorIndex = e.key;
                  final name = e.value.materialName.isNotEmpty ? e.value.materialName : 'Scale Channel ${e.key + 1}';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildSensorTareCard(
                      sensorIndex: sensorIndex,
                      materialName: name,
                      isDark: isDark,
                      onTare: () => _handleSync(sensorIndex, name),
                    ),
                  );
                }).toList().animate().fade(delay: 250.ms, duration: 300.ms).slideY(begin: 0.1),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 16,
          bottom: 16 + MediaQuery.of(context).padding.bottom,
        ),
        decoration: BoxDecoration(
          color: isDark ? kFigmaDarkBg : kFigmaWhite,
          border: Border(
            top: BorderSide(
              color: isDark ? kFigmaWhite.withValues(alpha: 0.1) : kFigmaLine,
            ),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FigmaSecondaryButton(
              text: widget.previouslyConfiguredCount != null
                  ? 'Step 1: Calibrate New Load Cells'
                  : 'Calibrate Scale Load Cell',
              onPressed: _syncingIndex != null
                  ? () {}
                  : () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CalibrationScreen(device: widget.device),
                        ),
                      );
                    },
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: TextButton(
                onPressed: _syncingIndex != null ? null : () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  foregroundColor: isDark ? kFigmaWhite : kFigmaCharcoal,
                ),
                child: Text(
                  'Finish / Skip Tare',
                  style: GoogleFonts.workSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isDark ? kFigmaWhite : kFigmaCharcoal,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSensorTareCard({
    required int sensorIndex,
    required String materialName,
    required bool isDark,
    required VoidCallback onTare,
  }) {
    final isSyncing = _syncingIndex == sensorIndex;
    final prevCount = widget.previouslyConfiguredCount;
    final isExistingSlot = prevCount != null && sensorIndex < prevCount;
    final isNewSlot = prevCount != null && sensorIndex >= prevCount;
    final subtitleText = isExistingSlot
        ? 'Already active — skip if container is full'
        : (isNewSlot
            ? 'New slot — calibrate first, then tare empty container'
            : 'Ready for zero point tare');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? kFigmaWhite.withValues(alpha: 0.05) : kFigmaWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSyncing
              ? kFigmaTerracotta
              : (isDark ? kFigmaWhite.withValues(alpha: 0.1) : kFigmaLine),
          width: isSyncing ? 2 : 1,
        ),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: kFigmaCharcoal.withValues(alpha: 0.04),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: kFigmaTerracotta.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.kitchen_rounded, color: kFigmaTerracotta, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        materialName,
                        style: GoogleFonts.fraunces(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: isDark ? kFigmaWhite : kFigmaCharcoal,
                        ),
                      ),
                    ),
                    if (isNewSlot) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: kFigmaTerracotta.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'NEW',
                          style: GoogleFonts.workSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: kFigmaTerracotta,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ] else if (isExistingSlot) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: kFigmaSage.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'ACTIVE',
                          style: GoogleFonts.workSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: kFigmaSage,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitleText,
                  style: GoogleFonts.workSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: _syncingIndex != null ? null : onTare,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isSyncing
                    ? kFigmaTerracotta.withValues(alpha: 0.2)
                    : kFigmaTerracotta,
                borderRadius: BorderRadius.circular(14),
                boxShadow: isSyncing
                    ? []
                    : [
                        BoxShadow(
                          color: kFigmaTerracotta.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: isSyncing
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isDark ? kFigmaWhite : kFigmaTerracotta,
                        ),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.tune_rounded, color: kFigmaWhite, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'TARE',
                          style: GoogleFonts.workSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: kFigmaWhite,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
