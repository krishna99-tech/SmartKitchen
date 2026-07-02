import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';
import '../models/kitchen_models.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class TareSyncScreen extends StatefulWidget {
  final KDevice device;
  const TareSyncScreen({super.key, required this.device});

  @override
  State<TareSyncScreen> createState() => _TareSyncScreenState();
}

class _TareSyncScreenState extends State<TareSyncScreen> {
  bool _syncing = false;

  Future<void> _handleSync() async {
    setState(() => _syncing = true);
    final store = context.read<KitchenStore>();
    
    // First tare the scale
    await store.tareDevice(widget.device.id);
    
    // Then send a sync command to force an update
    await store.api.sendDeviceCommand(widget.device.id, 'sync');
    
    if (mounted) {
      setState(() => _syncing = false);
      Navigator.pop(context); // Return to home
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? kSurface00 : kLightBg,
      appBar: AppBar(
        title: const Text('Tare & Sync',
            style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false, // Force them to sync or skip manually
      ),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120.w, height: 120.w,
                decoration: BoxDecoration(
                  color: kNeonCyan.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.scale_rounded, size: 60.sp, color: kNeonCyan),
              ),
              SizedBox(height: 32.h),
              Text(
                'Empty Your Device',
                style: TextStyle(fontSize: 24.sp, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 16.h),
              Text(
                'Please make sure your device is completely empty, or only has the empty container you want to use.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16.sp, color: isDark ? kTextSecDark : kTextSecLight),
              ),
              SizedBox(height: 48.h),
              
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _syncing ? null : _handleSync,
                  icon: _syncing
                      ? SizedBox(
                          width: 16.w, height: 16.w,
                          child: const CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.sync_rounded),
                  label: Text(_syncing ? 'Syncing...' : 'Tare & Sync'),
                  style: FilledButton.styleFrom(
                    minimumSize: Size(double.infinity, 54.h),
                    backgroundColor: kNeonCyan,
                    foregroundColor: Colors.black,
                  ),
                ),
              ),
              
              SizedBox(height: 16.h),
              
              TextButton(
                onPressed: _syncing ? null : () => Navigator.pop(context),
                child: Text('Skip for now', style: TextStyle(color: isDark ? kTextSecDark : kTextSecLight)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
