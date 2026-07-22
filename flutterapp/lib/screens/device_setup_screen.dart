import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';
import '../models/kitchen_models.dart';
import '../widgets/figma_components.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'tare_sync_screen.dart';

/// Screen shown when a device is paired but not configured (needs sensor labels + limits)
class DeviceSetupScreen extends StatefulWidget {
  final KDevice device;
  const DeviceSetupScreen({super.key, required this.device});

  @override
  State<DeviceSetupScreen> createState() => _DeviceSetupScreenState();
}

class _DeviceSetupScreenState extends State<DeviceSetupScreen> {
  late List<KSensorConfig> _sensors;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Initialize with existing sensors or blank ones
    _sensors = List.generate(
      widget.device.sensorCount,
      (i) => widget.device.sensors.length > i
          ? widget.device.sensors[i]
          : KSensorConfig(
              index: i,
              materialName: 'Material ${i + 1}',
              containerCapacity: 1000.0,
              weeklyHealthLimit: 0.0,
            ),
    );
  }

  Future<void> _save() async {
    // Validate all names filled
    if (_sensors.any((s) => s.materialName.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all material names.')),
      );
      return;
    }

    setState(() => _saving = true);
    final store = context.read<KitchenStore>();
    final ok = await store.saveConfig(
      widget.device.id,
      _sensors,
      widget.device.isConfigured,
    );
    if (mounted) {
      setState(() => _saving = false);
      if (ok) {
        final updatedDevice = widget.device.copyWith(sensors: _sensors);
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TareSyncScreen(device: updatedDevice),
          ),
        );
        // Refresh devices AFTER returning from TareSyncScreen to properly unmount this screen
        store.refreshDevices();

        // If this screen was pushed (e.g. from the settings menu) rather than being the root of the tab,
        // we must manually pop it so the user isn't stuck here.
        if (mounted && (ModalRoute.of(context)?.isFirst ?? true) == false) {
          Navigator.pop(context);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Configure ${widget.device.id}',
            style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18.sp,
                color: Theme.of(context).textTheme.headlineLarge?.color ??
                    kFigmaCharcoal)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: kFigmaCharcoal),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FigmaCard(
              padding: EdgeInsets.all(20.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Set Up ${widget.device.id}',
                    style: TextStyle(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w800,
                      color: kFigmaTerracotta,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    'Name each sensor and set optional weekly health limits.',
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: kFigmaCharcoalSoft,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 24.h),
            ...List.generate(_sensors.length, (i) {
              final accent = figmaMaterialAccent(i);
              return Padding(
                padding: EdgeInsets.only(bottom: 20.h),
                child: _SensorConfigCard(
                  sensor: _sensors[i],
                  index: i,
                  accent: accent,
                  onChanged: (updated) {
                    setState(() => _sensors[i] = updated);
                  },
                ),
              );
            }),
            SizedBox(height: 8.h),
            SizedBox(
              width: double.infinity,
              child: FigmaPrimaryButton(
                onPressed: _saving ? () {} : _save,
                isLoading: _saving,
                text: _saving ? 'Saving…' : 'Save Configuration',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SensorConfigCard extends StatefulWidget {
  final KSensorConfig sensor;
  final int index;
  final Color accent;
  final void Function(KSensorConfig) onChanged;

  const _SensorConfigCard({
    required this.sensor,
    required this.index,
    required this.accent,
    required this.onChanged,
  });

  @override
  State<_SensorConfigCard> createState() => _SensorConfigCardState();
}

class _SensorConfigCardState extends State<_SensorConfigCard> {
  late TextEditingController _nameCtrl;
  late TextEditingController _limitCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.sensor.materialName);
    _limitCtrl = TextEditingController(
        text: widget.sensor.weeklyHealthLimit > 0
            ? widget.sensor.weeklyHealthLimit.toStringAsFixed(0)
            : '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _limitCtrl.dispose();
    super.dispose();
  }

  void _notify() {
    widget.onChanged(widget.sensor.copyWith(
      materialName: _nameCtrl.text,
      containerCapacity: 0, // Auto-learned by backend
      weeklyHealthLimit: double.tryParse(_limitCtrl.text) ?? 0,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : kFigmaCharcoal;
    final hintColor = isDark ? Colors.white54 : kFigmaCharcoalSoft;
    final fillColor = isDark ? kFigmaDarkElevated : kFigmaCream2;
    final borderColor = isDark ? kFigmaDarkLine : kFigmaLine;

    return FigmaCard(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 32.w,
              height: 32.w,
              decoration: BoxDecoration(
                color: widget.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Center(
                child: Text(
                  '${widget.index + 1}',
                  style: TextStyle(
                      color: widget.accent,
                      fontWeight: FontWeight.w800,
                      fontSize: 14.sp),
                ),
              ),
            ),
            SizedBox(width: 10.w),
            Text('Sensor ${widget.index + 1}',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.sp,
                    color: textColor)),
          ]),
          SizedBox(height: 16.h),

          // Material name
          TextField(
            controller: _nameCtrl,
            onChanged: (_) => _notify(),
            style: TextStyle(color: textColor),
            decoration: InputDecoration(
              labelText: 'Material Name',
              hintText: 'e.g. Salt, Sugar, Flour',
              labelStyle: TextStyle(color: hintColor),
              hintStyle: TextStyle(color: hintColor),
              prefixIcon:
                  Icon(Icons.label_outline, color: widget.accent, size: 20.sp),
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
                borderSide: BorderSide(color: widget.accent, width: 1.5),
              ),
            ),
          ),
          SizedBox(height: 12.h),

          // Weekly health limit
          TextField(
            controller: _limitCtrl,
            onChanged: (_) => _notify(),
            keyboardType: TextInputType.number,
            style: TextStyle(color: textColor),
            decoration: InputDecoration(
              labelText: 'Weekly Health Limit (grams) ?" optional',
              hintText: 'Leave blank for no limit',
              labelStyle: TextStyle(color: hintColor),
              hintStyle: TextStyle(color: hintColor),
              prefixIcon:
                  Icon(Icons.favorite_outline, color: kFigmaSage, size: 20.sp),
              suffixText: 'g/week',
              suffixStyle: TextStyle(color: hintColor),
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
                borderSide: BorderSide(color: widget.accent, width: 1.5),
              ),
            ),
          ),

          SizedBox(height: 12.h),
          Row(
            children: [
              Icon(Icons.info_outline, size: 14.sp, color: hintColor),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  'Set a weekly limit to track healthy usage. '
                  'You\'ll get alerts when you approach or exceed it.',
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: hintColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
