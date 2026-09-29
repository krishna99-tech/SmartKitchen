import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';
import '../models/kitchen_models.dart';
import '../widgets/figma_components.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'calibration_screen.dart';

class TareSyncScreen extends StatefulWidget {
  final KDevice device;
  const TareSyncScreen({super.key, required this.device});

  @override
  State<TareSyncScreen> createState() => _TareSyncScreenState();
}

class _TareSyncScreenState extends State<TareSyncScreen> {
  String? _syncingSlot;

  Future<void> _handleSync(String slotId) async {
    final store = context.read<KitchenStore>();
    
    // Step 1: Send tare_start to wake up OLED with prompt
    await store.tareStartDevice(widget.device.id, slotId);

    // Step 2: Show dialog in app to confirm
    if (!mounted) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Empty Container?'),
        content: const Text('Please remove all contents from the container, then tap Confirm to tare.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm & Tare')),
        ]
      )
    );

    if (confirm != true) return;

    if (mounted) setState(() => _syncingSlot = slotId);
    
    // Step 3: Send actual tare
    debugPrint('====== [KITCHEN OS] SENDING TARE CMD FOR SENSOR: $slotId ======');
    await store.tareDevice(widget.device.id, slotId);
    
    if (mounted) {
      setState(() => _syncingSlot = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tare command sent!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Tare & Sync',
            style: TextStyle(fontWeight: FontWeight.w800, color: Theme.of(context).textTheme.headlineLarge?.color ?? kFigmaCharcoal)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false, // Force them to sync or skip manually
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120.w, height: 120.w,
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark 
                      ? kFigmaTerracotta.withValues(alpha: 0.2) 
                      : kFigmaTerracotta.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.scale_rounded, size: 60.sp, color: kFigmaTerracotta),
              ),
              SizedBox(height: 32.h),
              Text(
                'Empty Your Device',
                style: TextStyle(
                  fontSize: 24.sp, 
                  fontWeight: FontWeight.w800, 
                  color: Theme.of(context).brightness == Brightness.dark ? kFigmaWhite : kFigmaCharcoal
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                'Please make sure your device is completely empty, or only has the empty container you want to use.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16.sp, 
                  color: Theme.of(context).brightness == Brightness.dark ? kFigmaCream2 : kFigmaCharcoalSoft
                ),
              ),
              SizedBox(height: 48.h),
              
              if (widget.device.sensors.isEmpty)
                SizedBox(
                  width: double.infinity,
                  child: FigmaPrimaryButton(
                    onPressed: _syncingSlot != null ? () {} : () => _handleSync('d0'),
                    isLoading: _syncingSlot == 'd0',
                    text: _syncingSlot == 'd0' ? 'Syncing...' : 'Tare & Sync',
                  ),
                )
              else
                ...widget.device.sensors.asMap().entries.map((e) => Padding(
                  padding: EdgeInsets.only(bottom: 16.h),
                  child: SizedBox(
                    width: double.infinity,
                    child: FigmaPrimaryButton(
                      onPressed: _syncingSlot != null ? () {} : () => _handleSync('d${e.key}'),
                      isLoading: _syncingSlot == 'd${e.key}',
                      text: _syncingSlot == 'd${e.key}' ? 'Syncing...' : 'Tare ${e.value.materialName}',
                    ),
                  ),
                )),
              
              SizedBox(height: 16.h),
              
              TextButton(
                onPressed: _syncingSlot != null
                    ? null
                    : () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CalibrationScreen(device: widget.device),
                          ),
                        );
                      },
                child: const Text('Calibrate Scale',
                    style: TextStyle(color: kFigmaTerracotta, fontWeight: FontWeight.bold)),
              ),
              
              TextButton(
                onPressed: _syncingSlot != null ? null : () => Navigator.pop(context),
                child: const Text('Finish / Skip', style: TextStyle(color: kFigmaCharcoalSoft)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
