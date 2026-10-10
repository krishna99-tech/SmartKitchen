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

/// Interactive Calibration Studio for KitchenOS load cell sensors.
/// Steps: Pick scale → Zero Tare → Place Known Mass → Restore & Complete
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
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  // ── Communication Helpers ───────────────────────────────────────────────────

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

  int _getStepNumber() {
    switch (_step) {
      case _CalibStep.pickScale:
        return 1;
      case _CalibStep.tare:
        return 2;
      case _CalibStep.placeWeight:
      case _CalibStep.confirming:
        return 3;
      case _CalibStep.restore:
        return 4;
      case _CalibStep.done:
        return 4;
    }
  }

  // ── Breadcrumb Navigation Visualizer ────────────────────────────────────────

  Widget _buildBreadcrumbs(bool isDark) {
    final currentStepNum = _getStepNumber();
    final steps = [
      {'num': '1', 'title': 'Select'},
      {'num': '2', 'title': 'Tare'},
      {'num': '3', 'title': 'Weight'},
      {'num': '4', 'title': 'Done'},
    ];

    return Container(
      padding: EdgeInsets.symmetric(vertical: 6.h, horizontal: 6.w),
      decoration: BoxDecoration(
        color: isDark ? kFigmaDarkCard : kFigmaCream2,
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(
          color: isDark ? kFigmaWhite.withValues(alpha: 0.08) : kFigmaLine,
        ),
      ),
      child: Row(
        children: List.generate(steps.length, (index) {
          final stepNum = index + 1;
          final isActive = stepNum == currentStepNum;
          final isCompleted = stepNum < currentStepNum;

          final title = steps[index]['title']!;

          return Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 2.w),
              margin: EdgeInsets.symmetric(horizontal: 2.w),
              decoration: BoxDecoration(
                color: isActive
                    ? kFigmaTerracotta
                    : isCompleted
                        ? (isDark ? kFigmaSage.withValues(alpha: 0.2) : kFigmaSage.withValues(alpha: 0.15))
                        : Colors.transparent,
                borderRadius: BorderRadius.circular(18.r),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: kFigmaTerracotta.withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : [],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isCompleted) ...[
                    Icon(
                      Icons.check_circle_rounded,
                      size: 14.sp,
                      color: kFigmaSage,
                    ),
                    SizedBox(width: 3.w),
                  ] else ...[
                    Container(
                      width: 16.w,
                      height: 16.w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isActive
                            ? kFigmaWhite.withValues(alpha: 0.25)
                            : (isDark ? kFigmaWhite.withValues(alpha: 0.1) : kFigmaLine),
                      ),
                      child: Center(
                        child: Text(
                          '$stepNum',
                          style: GoogleFonts.workSans(
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w800,
                            color: isActive
                                ? kFigmaWhite
                                : (isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 4.w),
                  ],
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      title,
                      style: GoogleFonts.workSans(
                        fontSize: 11.sp,
                        fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                        color: isActive
                            ? kFigmaWhite
                            : isCompleted
                                ? (isDark ? kFigmaSage : kFigmaSage)
                                : (isDark ? kFigmaCream2 : kFigmaCharcoalSoft),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  // ── STEP 1: Select Scale Sensor ─────────────────────────────────────────────

  Widget _buildPickScale(bool isDark) {
    final sensors = widget.device.sensors;
    final count = widget.device.sensorCount;
    final textColor = isDark ? kFigmaWhite : kFigmaCharcoal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StepHeader(
          step: 1,
          title: 'Select Load Sensor',
          subtitle: 'Choose which scale channel on "${widget.device.name}" you want to calibrate.',
        ),
        SizedBox(height: 24.h),
        ...List.generate(count, (i) {
          final name = sensors.length > i && sensors[i].materialName.isNotEmpty
              ? sensors[i].materialName
              : 'Scale Channel ${i + 1}';
          final accent = figmaMaterialAccent(i);
          final selected = _selectedScale == i;

          return Padding(
            padding: EdgeInsets.only(bottom: 14.h),
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _selectedScale = i);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.all(20.w),
                decoration: BoxDecoration(
                  color: selected
                      ? (isDark ? accent.withValues(alpha: 0.15) : accent.withValues(alpha: 0.08))
                      : (isDark ? kFigmaDarkCard : kFigmaWhite),
                  borderRadius: BorderRadius.circular(24.r),
                  border: Border.all(
                    color: selected ? accent : (isDark ? kFigmaDarkLine : kFigmaLine),
                    width: selected ? 2 : 1,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.25),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ]
                      : [
                          BoxShadow(
                            color: kFigmaCharcoal.withValues(alpha: 0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        // Squircle Icon Badge with Pulse Glow
                        Container(
                          width: 48.w,
                          height: 48.w,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: selected ? 0.25 : 0.15),
                            borderRadius: BorderRadius.circular(16.r),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.scale_rounded,
                              color: accent,
                              size: 24.sp,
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
                                style: GoogleFonts.fraunces(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 17.sp,
                                  color: textColor,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                selected
                                    ? 'Ready for load cell calibration'
                                    : 'Tap to select this load cell',
                                style: GoogleFonts.workSans(
                                  color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Custom Interactive Radio Core
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 24.w,
                          height: 24.w,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected ? accent : Colors.transparent,
                            border: Border.all(
                              color: selected
                                  ? accent
                                  : (isDark ? kFigmaWhite.withValues(alpha: 0.3) : kFigmaCharcoalSoft),
                              width: 2,
                            ),
                          ),
                          child: selected
                              ? Icon(Icons.check_rounded, color: kFigmaWhite, size: 16.sp)
                              : null,
                        ),
                      ],
                    ),
                    if (selected) ...[
                      SizedBox(height: 16.h),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                        decoration: BoxDecoration(
                          color: isDark ? kFigmaWhite.withValues(alpha: 0.05) : kFigmaWhite,
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(
                            color: isDark ? kFigmaWhite.withValues(alpha: 0.08) : kFigmaLine,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 6.w,
                                  height: 6.w,
                                  decoration: const BoxDecoration(
                                    color: kFigmaSage,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Text(
                                  'Sensor Node Online',
                                  style: GoogleFonts.workSans(
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? kFigmaWhite : kFigmaCharcoal,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'Target: Zero & Mass',
                              style: GoogleFonts.workSans(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w600,
                                color: accent,
                              ),
                            ),
                          ],
                        ),
                      ).animate().fade(duration: 200.ms).slideY(begin: -0.1),
                    ],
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
            icon: Icons.arrow_forward_rounded,
            text: 'Begin Calibration Wizard',
            onPressed: () async {
              await _sendCommand('calib_start_$_selectedScale', 'calibration_started');
              if (_errorMsg == null) _nextStep();
            },
          ),
        ),
      ],
    );
  }

  // ── STEP 2: Tare Zero Balance ───────────────────────────────────────────────

  Widget _buildTare(bool isDark) {
    final name = widget.device.sensors.length > _selectedScale &&
            widget.device.sensors[_selectedScale].materialName.isNotEmpty
        ? widget.device.sensors[_selectedScale].materialName
        : 'Scale ${_selectedScale + 1}';
    final accent = figmaMaterialAccent(_selectedScale);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _StepHeader(
          step: 2,
          title: 'Zero Balance (Tare)',
          subtitle: 'Completely remove all items from "$name" scale container so it reads zero mass.',
        ),
        SizedBox(height: 36.h),
        
        // Digital Instrument Display Gauge
        AnimatedBuilder(
          animation: _pulseCtrl,
          builder: (_, __) => Container(
            width: double.infinity,
            padding: EdgeInsets.all(28.w),
            decoration: BoxDecoration(
              color: isDark ? kFigmaDarkCard : kFigmaWhite,
              borderRadius: BorderRadius.circular(24.r),
              border: Border.all(
                color: accent.withValues(alpha: 0.4),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.15 * _pulseCtrl.value),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8.w,
                        height: 8.w,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        'ZERO TARGET LOAD',
                        style: GoogleFonts.workSans(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w800,
                          color: accent,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 20.h),
                Text(
                  '0.00 g',
                  style: GoogleFonts.fraunces(
                    fontSize: 48.sp,
                    fontWeight: FontWeight.w800,
                    color: isDark ? kFigmaWhite : kFigmaCharcoal,
                    letterSpacing: -1.0,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  'Make sure scale platform is 100% empty',
                  style: GoogleFonts.workSans(
                    fontSize: 13.sp,
                    color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                  ),
                ),
              ],
            ),
          ),
        ),

        SizedBox(height: 36.h),
        SizedBox(
          width: double.infinity,
          child: FigmaPrimaryButton(
            icon: Icons.scale_rounded,
            text: 'Tare Scale to 0.0g',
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

  // ── STEP 3: Place Known Mass & Calibrate ────────────────────────────────────

  Widget _buildPlaceWeight(bool isDark) {
    final accent = figmaMaterialAccent(_selectedScale);
    final textColor = isDark ? kFigmaWhite : kFigmaCharcoal;
    final hintColor = isDark ? kFigmaCream2 : kFigmaCharcoalSoft;
    final fillColor = isDark ? kFigmaDarkElevated : kFigmaCream2;
    final borderColor = isDark ? kFigmaDarkLine : kFigmaLine;

    final presetWeights = [100, 250, 500, 1000];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepHeader(
          step: 3,
          title: 'Place Calibration Mass',
          subtitle: 'Place an object with a known weight on the scale platform, then specify its exact weight.',
        ),
        SizedBox(height: 24.h),

        // Quick Preset Mass Chips
        Text(
          'QUICK WEIGHT PRESETS',
          style: GoogleFonts.workSans(
            fontSize: 10.sp,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: hintColor,
          ),
        ),
        SizedBox(height: 10.h),
        Row(
          children: presetWeights.map((w) {
            final isSelected = _weightCtrl.text == '$w';
            return Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.w),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _weightCtrl.text = '$w');
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? accent
                          : (isDark ? kFigmaDarkCard : kFigmaWhite),
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(
                        color: isSelected ? accent : borderColor,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '${w}g',
                        style: GoogleFonts.workSans(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? kFigmaWhite : textColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),

        SizedBox(height: 24.h),

        // Input Field
        TextField(
          controller: _weightCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: GoogleFonts.workSans(color: textColor, fontSize: 18.sp, fontWeight: FontWeight.w700),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
          decoration: InputDecoration(
            labelText: 'Known Weight Value',
            hintText: 'Enter mass in grams (e.g. 500)',
            labelStyle: TextStyle(color: hintColor),
            hintStyle: TextStyle(color: hintColor),
            prefixIcon: Icon(Icons.balance_rounded, color: accent, size: 22.sp),
            suffixText: 'GRAMS',
            suffixStyle: GoogleFonts.workSans(color: accent, fontWeight: FontWeight.w800, fontSize: 12.sp),
            filled: true,
            fillColor: fillColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16.r),
              borderSide: BorderSide(color: borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16.r),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16.r),
              borderSide: BorderSide(color: accent, width: 2),
            ),
          ),
        ),

        SizedBox(height: 32.h),
        SizedBox(
          width: double.infinity,
          child: FigmaPrimaryButton(
            icon: Icons.check_circle_rounded,
            text: 'Calibrate & Save Mass',
            isLoading: _busy,
            onPressed: _busy
                ? null
                : () async {
                    final w = double.tryParse(_weightCtrl.text.trim());
                    if (w == null || w <= 0) {
                      setState(() => _errorMsg = 'Please enter a valid calibration mass in grams.');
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

  // ── STEP 4: Confirming / Saving ─────────────────────────────────────────────

  Widget _buildConfirming() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 40.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: kFigmaTerracotta, strokeWidth: 3),
            SizedBox(height: 24.h),
            Text(
              'Writing Load Cell Multiplier…',
              style: GoogleFonts.fraunces(
                fontSize: 20.sp,
                fontWeight: FontWeight.w700,
                color: kFigmaCharcoalSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── STEP 5: Restore Scale Contents ──────────────────────────────────────────

  Widget _buildRestore(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const _StepHeader(
          step: 4,
          title: 'Restore Container Contents',
          subtitle: 'Remove the test weight and place your ingredients back into the container.',
        ),
        SizedBox(height: 36.h),
        Container(
          padding: EdgeInsets.all(24.w),
          decoration: BoxDecoration(
            color: kFigmaSage.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.inventory_2_rounded, size: 64.sp, color: kFigmaSage),
        ),
        SizedBox(height: 36.h),
        SizedBox(
          width: double.infinity,
          child: FigmaPrimaryButton(
            icon: Icons.done_all_rounded,
            text: 'Finish Calibration',
            isLoading: _busy,
            onPressed: _busy
                ? null
                : () async {
                    await _sendCommand('calib_finish_$_selectedScale', 'calibration_finished');
                    if (_errorMsg == null) setState(() => _step = _CalibStep.done);
                  },
          ),
        ),
      ],
    );
  }

  // ── STEP 6: Completion Certificate Screen ──────────────────────────────────

  Widget _buildDone(bool isDark) {
    final name = widget.device.sensors.length > _selectedScale &&
            widget.device.sensors[_selectedScale].materialName.isNotEmpty
        ? widget.device.sensors[_selectedScale].materialName
        : 'Scale ${_selectedScale + 1}';

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 100.w,
            height: 100.w,
            decoration: BoxDecoration(
              color: kFigmaSage.withValues(alpha: 0.15),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: kFigmaSage.withValues(alpha: 0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(Icons.verified_rounded, size: 56.sp, color: kFigmaSage),
          ).animate().scale(
                begin: const Offset(0.5, 0.5),
                duration: 450.ms,
                curve: Curves.elasticOut,
              ),
          SizedBox(height: 24.h),
          Text(
            'Calibration Successful!',
            style: GoogleFonts.fraunces(
              fontSize: 26.sp,
              fontWeight: FontWeight.w800,
              color: isDark ? kFigmaWhite : kFigmaCharcoal,
              letterSpacing: -0.5,
            ),
          ).animate().fade(delay: 200.ms),
          SizedBox(height: 8.h),
          Text(
            '"$name" load cell has been calibrated with zero balance accuracy.',
            textAlign: TextAlign.center,
            style: GoogleFonts.workSans(
              fontSize: 14.sp,
              color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
              height: 1.4,
            ),
          ).animate().fade(delay: 300.ms),
          SizedBox(height: 36.h),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FigmaPrimaryButton(
                icon: Icons.scale_rounded,
                text: 'Go to Zero Scale & Tare Menu',
                onPressed: () {
                  final store = Provider.of<KitchenStore>(context, listen: false);
                  if (store.activeDevice != null) {
                    Navigator.pushReplacement(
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
                      text: 'Done / Exit',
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

  // ── BUILD MAIN SCREEN ───────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (_step != _CalibStep.done) {
          final store = context.read<KitchenStore>();
          await store.calibrateCancelDevice(widget.device.id);
        }
        if (context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: isDark ? kFigmaDarkBg : kFigmaWhite,
        appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Scale Calibration Studio',
          style: GoogleFonts.fraunces(
            fontSize: 20.sp,
            fontWeight: FontWeight.w700,
            color: isDark ? kFigmaWhite : kFigmaCharcoal,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          Center(
            child: GestureDetector(
              onTap: () async {
                if (_step != _CalibStep.done) {
                  final store = context.read<KitchenStore>();
                  await store.calibrateCancelDevice(widget.device.id);
                }
                if (context.mounted) Navigator.pop(context);
              },
              child: Container(
                margin: EdgeInsets.only(right: 16.w),
                padding: EdgeInsets.all(8.w),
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
                  size: 20.sp,
                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 40.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Interactive Step Breadcrumbs
              _buildBreadcrumbs(isDark),
              SizedBox(height: 24.h),

              // Error Banner
              if (_errorMsg != null) ...[
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: kFigmaDanger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(color: kFigmaDanger.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline_rounded,
                          color: kFigmaDanger, size: 20.sp),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          _errorMsg!,
                          style: GoogleFonts.workSans(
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

              // Animated Step Switcher
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: KeyedSubtree(
                  key: ValueKey(_step),
                  child: switch (_step) {
                    _CalibStep.pickScale => _buildPickScale(isDark),
                    _CalibStep.tare => _buildTare(isDark),
                    _CalibStep.placeWeight => _buildPlaceWeight(isDark),
                    _CalibStep.confirming => _buildConfirming(),
                    _CalibStep.restore => _buildRestore(isDark),
                    _CalibStep.done => _buildDone(isDark),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ));
  }
}

// ── Step Header Helper ───────────────────────────────────────────────────────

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
            color: kFigmaTerracotta.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Text(
            'CALIBRATION STEP $step',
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
          style: GoogleFonts.workSans(
            fontSize: 14.sp,
            color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}
