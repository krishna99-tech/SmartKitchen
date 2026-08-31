import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../core/theme/colors.dart';
import '../models/kitchen_models.dart';
import '../providers/kitchen_store.dart';
import '../widgets/figma_components.dart';
import 'tare_sync_screen.dart';

/// 3-step calibration flow for a single KitchenOS device.
/// Steps: Pick scale → Tare (empty) → Place known weight & confirm
class CalibrationScreen extends StatefulWidget {
  final KDevice device;
  const CalibrationScreen({super.key, required this.device});

  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}

enum _CalibStep { pickScale, tare, placeWeight, confirming, restore, done }

class _CalibrationScreenState extends State<CalibrationScreen>
    with SingleTickerProviderStateMixin {
  _CalibStep _step = _CalibStep.pickScale;
  int _selectedScale = 0;
  bool _busy = false;
  String? _errorMsg;

  final _weightCtrl = TextEditingController();
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  // ── helpers ──────────────────────────────────────────────────────────────

  Future<void> _sendCommand(String action, String expectedStatus) async {
    setState(() {
      _busy = true;
      _errorMsg = null;
    });
    try {
      final store = context.read<KitchenStore>();
      final ok = await store.calibrateDevice(
        deviceId: widget.device.id,
        action: action,
        expectedStatus: expectedStatus,
        scaleIndex: _selectedScale,
      );
      if (!ok && mounted) {
        setState(() => _errorMsg = 'Command failed — check device connection.');
      }
    } catch (e) {
      if (mounted) setState(() => _errorMsg = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _nextStep() {
    const order = _CalibStep.values;
    final idx = order.indexOf(_step);
    if (idx < order.length - 1) setState(() => _step = order[idx + 1]);
  }

  // ── steps ────────────────────────────────────────────────────────────────

  Widget _buildPickScale(bool isDark) {
    final sensors = widget.device.sensors;
    final count = widget.device.sensorCount;
    final textColor = isDark ? kFigmaWhite : kFigmaCharcoal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepHeader(
          step: 1,
          title: 'Select Scale to Calibrate',
          subtitle: 'Choose which scale (sensor) you want to calibrate.',
        ),
        SizedBox(height: 24.h),
        ...List.generate(count, (i) {
          final name = sensors.length > i ? sensors[i].materialName : 'Sensor ${i + 1}';
          final accent = figmaMaterialAccent(i);
          final selected = _selectedScale == i;
          return Padding(
            padding: EdgeInsets.only(bottom: 12.h),
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _selectedScale = i);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
                decoration: BoxDecoration(
                  color: selected
                      ? accent.withValues(alpha: 0.12)
                      : (isDark ? kFigmaDarkCard : kFigmaWhite),
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                    color: selected ? accent : (isDark ? kFigmaDarkLine : kFigmaLine),
                    width: selected ? 2 : 1,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.18),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40.w,
                      height: 40.w,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(
                            color: accent,
                            fontWeight: FontWeight.w800,
                            fontSize: 16.sp,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 16.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: GoogleFonts.workSans(
                              fontWeight: FontWeight.w700,
                              fontSize: 15.sp,
                              color: textColor,
                            ),
                          ),
                          Text(
                            'Scale ${i + 1}',
                            style: TextStyle(
                              color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                              fontSize: 12.sp,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (selected)
                      Icon(Icons.check_circle_rounded, color: accent, size: 24.sp),
                  ],
                ),
              ),
            ),
          );
        }),
        SizedBox(height: 32.h),
        SizedBox(
          width: double.infinity,
          child: FigmaPrimaryButton(
            icon: Icons.tune_rounded,
            text: 'Start Calibration',
            onPressed: () async {
              await _sendCommand('calib_start_$_selectedScale', 'calibration_started');
              if (_errorMsg == null) _nextStep();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTare(bool isDark) {
    final name = widget.device.sensors.length > _selectedScale
        ? widget.device.sensors[_selectedScale].materialName
        : 'Sensor ${_selectedScale + 1}';
    final accent = figmaMaterialAccent(_selectedScale);

    return Column(
      children: [
        _StepHeader(
          step: 2,
          title: 'Empty the Container',
          subtitle: 'Remove ALL contents from "$name" container, then tap Tare.',
        ),
        SizedBox(height: 40.h),
        // Animated scale icon
        AnimatedBuilder(
          animation: _pulseCtrl,
          builder: (_, __) => Transform.scale(
            scale: 0.96 + 0.04 * _pulseCtrl.value,
            child: Container(
              width: 120.w,
              height: 120.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  accent.withValues(alpha: 0.18),
                  accent.withValues(alpha: 0.04),
                ]),
                border: Border.all(color: accent.withValues(alpha: 0.3), width: 2),
              ),
              child: Icon(Icons.scale_rounded, size: 56.sp, color: accent),
            ),
          ),
        ),
        SizedBox(height: 16.h),
        Text(
          'Container must be EMPTY',
          style: GoogleFonts.workSans(
            fontWeight: FontWeight.w700,
            fontSize: 14.sp,
            color: accent,
            letterSpacing: 0.5,
          ),
        ),
        SizedBox(height: 40.h),
        SizedBox(
          width: double.infinity,
          child: FigmaPrimaryButton(
            icon: Icons.balance_rounded,
            text: 'Tare (Zero) Scale',
            isLoading: _busy,
            onPressed: _busy
                ? null
                : () async {
                    await _sendCommand('calib_tare_$_selectedScale', 'calibration_tared');
                    if (_errorMsg == null) _nextStep();
                  },
          ),
        ),
      ],
    );
  }

  Widget _buildPlaceWeight(bool isDark) {
    final accent = figmaMaterialAccent(_selectedScale);
    final textColor = isDark ? kFigmaWhite : kFigmaCharcoal;
    final hintColor = isDark ? kFigmaCream2 : kFigmaCharcoalSoft;
    final fillColor = isDark ? kFigmaDarkElevated : kFigmaCream2;
    final borderColor = isDark ? kFigmaDarkLine : kFigmaLine;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepHeader(
          step: 3,
          title: 'Place Known Weight',
          subtitle: 'Place an object of known weight on the scale, then enter the weight below.',
        ),
        SizedBox(height: 32.h),
        // Illustration card
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(20.w),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: accent.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              Icon(Icons.kitchen_rounded, size: 40.sp, color: accent),
              SizedBox(width: 16.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tip: Use a calibration weight',
                        style: GoogleFonts.workSans(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.sp,
                            color: textColor)),
                    SizedBox(height: 4.h),
                    Text(
                      'Or use a household item with a known weight (e.g. a 500 g bag of sugar).',
                      style: TextStyle(fontSize: 12.sp, color: hintColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 24.h),
        TextField(
          controller: _weightCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: textColor, fontSize: 16.sp),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
          decoration: InputDecoration(
            labelText: 'Known Weight',
            hintText: 'e.g. 500',
            labelStyle: TextStyle(color: hintColor),
            hintStyle: TextStyle(color: hintColor),
            prefixIcon: Icon(Icons.scale_rounded, color: accent, size: 20.sp),
            suffixText: 'grams',
            suffixStyle: TextStyle(color: hintColor, fontWeight: FontWeight.w600),
            filled: true,
            fillColor: fillColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide(color: borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide(color: accent, width: 1.5),
            ),
          ),
        ),
        SizedBox(height: 32.h),
        SizedBox(
          width: double.infinity,
          child: FigmaPrimaryButton(
            icon: Icons.check_rounded,
            text: 'Confirm & Save Calibration',
            isLoading: _busy,
            onPressed: _busy
                ? null
                : () async {
                    final w = double.tryParse(_weightCtrl.text.trim());
                    if (w == null || w <= 0) {
                      setState(() => _errorMsg = 'Please enter a valid weight in grams.');
                      return;
                    }
                    setState(() => _step = _CalibStep.confirming);
                    await _sendCommand('calib_confirm_${_selectedScale}_${w.toStringAsFixed(1)}', 'calibration_complete');
                    if (_errorMsg == null) {
                      setState(() => _step = _CalibStep.restore);
                    } else {
                      setState(() => _step = _CalibStep.placeWeight);
                    }
                  },
          ),
        ),
      ],
    );
  }

  Widget _buildConfirming() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: kFigmaTerracotta, strokeWidth: 2.5),
          SizedBox(height: 24.h),
          Text(
            'Saving calibration…',
            style: GoogleFonts.workSans(
              fontSize: 16.sp,
              fontWeight: FontWeight.w600,
              color: kFigmaCharcoalSoft,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRestore(bool isDark) {
    final textColor = isDark ? kFigmaWhite : kFigmaCharcoal;
    return Column(children: [
      const _StepHeader(step: 4, title: 'Restore Contents', subtitle: 'Remove the test weight, restore contents, then finish. No inventory event will be recorded.'),
      SizedBox(height: 36.h),
      Icon(Icons.inventory_2_rounded, size: 72.sp, color: kFigmaTerracotta),
      SizedBox(height: 28.h),
      SizedBox(width: double.infinity, child: FigmaPrimaryButton(
        icon: Icons.done_rounded, text: 'Finish Calibration', isLoading: _busy,
        onPressed: _busy ? null : () async {
          await _sendCommand('calib_finish_$_selectedScale', 'calibration_finished');
          if (_errorMsg == null) setState(() => _step = _CalibStep.done);
        },
      )),
    ]);
  }

  Widget _buildDone(bool isDark) {
    final name = widget.device.sensors.length > _selectedScale
        ? widget.device.sensors[_selectedScale].materialName
        : 'Sensor ${_selectedScale + 1}';

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 100.w,
            height: 100.w,
            decoration: BoxDecoration(
              color: kFigmaSage.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_circle_rounded, size: 56.sp, color: kFigmaSage),
          ).animate().scale(
                begin: const Offset(0.5, 0.5),
                duration: 400.ms,
                curve: Curves.elasticOut,
              ),
          SizedBox(height: 24.h),
          Text(
            'Calibration Complete!',
            style: GoogleFonts.fraunces(
              fontSize: 24.sp,
              fontWeight: FontWeight.w700,
              color: isDark ? kFigmaWhite : kFigmaCharcoal,
            ),
          ).animate().fade(delay: 200.ms),
          SizedBox(height: 12.h),
          Text(
            '"$name" is now calibrated and ready.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15.sp,
              color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
            ),
          ).animate().fade(delay: 300.ms),
          SizedBox(height: 40.h),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FigmaPrimaryButton(
                icon: Icons.scale_rounded,
                text: 'Tare & Sync Menu',
                onPressed: () {
                  final store = Provider.of<KitchenStore>(context, listen: false);
                  if (store.activeDevice != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TareSyncScreen(device: store.activeDevice!),
                      ),
                    );
                  }
                },
              ),
              SizedBox(height: 12.h),
              Row(
                children: [
                  Expanded(
                    child: FigmaSecondaryButton(
                      icon: Icons.refresh_rounded,
                      text: 'Calibrate Another',
                      onPressed: () {
                        setState(() {
                          _step = _CalibStep.pickScale;
                          _weightCtrl.clear();
                          _errorMsg = null;
                        });
                      },
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: FigmaSecondaryButton(
                      icon: Icons.done_rounded,
                      text: 'Done',
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ],
              ),
            ],
          ).animate().fade(delay: 400.ms),
        ],
      ),
    );
  }

  // ── build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Progress bar value (0.0 → 1.0)
    final progressValues = {
      _CalibStep.pickScale: 0.2,
      _CalibStep.tare: 0.5,
      _CalibStep.placeWeight: 0.8,
      _CalibStep.confirming: 0.9,
      _CalibStep.restore: 0.95,
      _CalibStep.done: 1.0,
    };

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Scale Calibration',
            style: GoogleFonts.fraunces(
              fontSize: 20.sp,
              fontWeight: FontWeight.w700,
              color: isDark ? kFigmaWhite : kFigmaCharcoal,
            ),
          ),
        ),
        iconTheme: IconThemeData(color: isDark ? kFigmaWhite : kFigmaCharcoal),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
            height: 4,
            child: LinearProgressIndicator(
              value: progressValues[_step] ?? 0.2,
              backgroundColor: isDark ? kFigmaDarkLine : kFigmaLine,
              color: kFigmaTerracotta,
              minHeight: 4,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 40.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Error banner
              if (_errorMsg != null) ...[
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: kFigmaDanger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: kFigmaDanger.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline_rounded,
                          color: kFigmaDanger, size: 20.sp),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          _errorMsg!,
                          style: TextStyle(
                            color: kFigmaDanger,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _errorMsg = null),
                        child: Icon(Icons.close_rounded,
                            color: kFigmaDanger, size: 18.sp),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 20.h),
              ],
              // Current step content
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: KeyedSubtree(
                  key: ValueKey(_step),
                  child: switch (_step) {
                    _CalibStep.pickScale  => _buildPickScale(isDark),
                    _CalibStep.tare       => _buildTare(isDark),
                    _CalibStep.placeWeight => _buildPlaceWeight(isDark),
                    _CalibStep.confirming  => _buildConfirming(),
                    _CalibStep.restore     => _buildRestore(isDark),
                    _CalibStep.done        => _buildDone(isDark),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Reusable step header ──────────────────────────────────────────────────────

class _StepHeader extends StatelessWidget {
  final int step;
  final String title;
  final String subtitle;

  const _StepHeader({
    required this.step,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: kFigmaTerracotta.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Text(
            'STEP $step',
            style: GoogleFonts.workSans(
              color: kFigmaTerracotta,
              fontWeight: FontWeight.w800,
              fontSize: 10.sp,
              letterSpacing: 1.2,
            ),
          ),
        ),
        SizedBox(height: 10.h),
        Text(
          title,
          style: GoogleFonts.fraunces(
            fontSize: 22.sp,
            fontWeight: FontWeight.w700,
            color: isDark ? kFigmaWhite : kFigmaCharcoal,
            letterSpacing: -0.3,
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 14.sp,
            color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}
