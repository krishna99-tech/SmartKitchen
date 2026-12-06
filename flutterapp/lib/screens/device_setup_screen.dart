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
  late int _initialConfiguredCount;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Initialize with existing sensors or blank ones
    final initialCount = widget.device.sensors.isNotEmpty
        ? widget.device.sensors.length
        : (widget.device.sensorCount > 0 ? widget.device.sensorCount : 1);
    _initialConfiguredCount = widget.device.isConfigured ? initialCount : 0;

    _sensors = List.generate(
      initialCount,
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

  void _addScale() {
    if (_sensors.length >= 6) return;
    setState(() {
      final nextIdx = _sensors.length;
      _sensors.add(
        KSensorConfig(
          index: nextIdx,
          materialName: 'Material ${nextIdx + 1}',
          containerCapacity: 1000.0,
          weeklyHealthLimit: 0.0,
        ),
      );
    });
  }

  void _removeScale() {
    if (_sensors.length <= 1) return;
    setState(() {
      _sensors.removeLast();
    });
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
    final normalizedSensors = _sensors
        .map((s) => s.containerCapacity > 0
            ? s
            : s.copyWith(containerCapacity: 1000.0))
        .toList();
    final store = context.read<KitchenStore>();
    final ok = await store.saveConfig(
      widget.device.id,
      normalizedSensors,
      widget.device.isConfigured,
    );
    if (mounted) {
      setState(() => _saving = false);
      if (ok) {
        final updatedDevice = widget.device.copyWith(
          sensors: normalizedSensors,
          sensorCount: normalizedSensors.length,
        );
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TareSyncScreen(
              device: updatedDevice,
              previouslyConfiguredCount:
                  (_initialConfiguredCount > 0 && normalizedSensors.length > _initialConfiguredCount)
                      ? _initialConfiguredCount
                      : null,
            ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : kFigmaCharcoal;
    final hintColor = isDark ? Colors.white54 : kFigmaCharcoalSoft;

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
                    'Configure scale count, container capacity, and optional health limits.',
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: kFigmaCharcoalSoft,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),

            // Active Scales Stepper Card (N+1 / N-1)
            FigmaCard(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
              child: Row(
                children: [
                  Container(
                    width: 40.w,
                    height: 40.w,
                    decoration: BoxDecoration(
                      color: kFigmaTerracotta.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(Icons.scale_rounded, color: kFigmaTerracotta, size: 22.sp),
                  ),
                  SizedBox(width: 14.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Active Scales (${_sensors.length}/6)',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15.sp,
                            color: textColor,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          'Adjust number of load cell sensors',
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: hintColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        color: _sensors.length > 1 ? kFigmaTerracotta : Colors.grey.withValues(alpha: 0.4),
                        onPressed: _sensors.length > 1 ? _removeScale : null,
                        tooltip: 'Decrease scale count',
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                        decoration: BoxDecoration(
                          color: kFigmaTerracotta.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          '${_sensors.length}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16.sp,
                            color: kFigmaTerracotta,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        color: _sensors.length < 6 ? kFigmaTerracotta : Colors.grey.withValues(alpha: 0.4),
                        onPressed: _sensors.length < 6 ? _addScale : null,
                        tooltip: 'Increase scale count',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 20.h),
            ...List.generate(_sensors.length, (i) {
              final accent = figmaMaterialAccent(i);
              return Padding(
                padding: EdgeInsets.only(bottom: 20.h),
                child: _SensorConfigCard(
                  key: ValueKey('sensor_card_${_sensors[i].index}_$i'),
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
    super.key,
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
  late TextEditingController _capacityCtrl;
  late TextEditingController _limitCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.sensor.materialName);
    _capacityCtrl = TextEditingController(
      text: widget.sensor.containerCapacity > 0
          ? widget.sensor.containerCapacity.toStringAsFixed(0)
          : '1000',
    );
    _limitCtrl = TextEditingController(
        text: widget.sensor.weeklyHealthLimit > 0
            ? widget.sensor.weeklyHealthLimit.toStringAsFixed(0)
            : '');
  }

  @override
  void didUpdateWidget(covariant _SensorConfigCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sensor != widget.sensor) {
      if (_nameCtrl.text != widget.sensor.materialName) {
        _nameCtrl.text = widget.sensor.materialName;
      }
      final curCap = double.tryParse(_capacityCtrl.text.trim()) ?? 0.0;
      if (curCap != widget.sensor.containerCapacity) {
        _capacityCtrl.text = widget.sensor.containerCapacity > 0
            ? widget.sensor.containerCapacity.toStringAsFixed(0)
            : '';
      }
      final curLimit = double.tryParse(_limitCtrl.text.trim()) ?? 0.0;
      if (curLimit != widget.sensor.weeklyHealthLimit) {
        _limitCtrl.text = widget.sensor.weeklyHealthLimit > 0
            ? widget.sensor.weeklyHealthLimit.toStringAsFixed(0)
            : '';
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _capacityCtrl.dispose();
    _limitCtrl.dispose();
    super.dispose();
  }

  void _notify() {
    final capParsed = double.tryParse(_capacityCtrl.text.trim());
    widget.onChanged(widget.sensor.copyWith(
      materialName: _nameCtrl.text,
      containerCapacity: (capParsed != null && capParsed > 0) ? capParsed : 0.0,
      weeklyHealthLimit: double.tryParse(_limitCtrl.text.trim()) ?? 0,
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

          // Container capacity
          TextField(
            controller: _capacityCtrl,
            onChanged: (_) => _notify(),
            keyboardType: TextInputType.number,
            style: TextStyle(color: textColor),
            decoration: InputDecoration(
              labelText: 'Container Capacity (grams)',
              hintText: 'Default 1000g',
              labelStyle: TextStyle(color: hintColor),
              hintStyle: TextStyle(color: hintColor),
              prefixIcon:
                  Icon(Icons.fitness_center_outlined, color: widget.accent, size: 20.sp),
              suffixText: 'g',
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
              labelText: 'Weekly Health Limit (grams) – optional',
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
                  'Default container capacity is 1000g. '
                  'Weekly health limit is optional for usage tracking.',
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
