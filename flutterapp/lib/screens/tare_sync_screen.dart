import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/kitchen_store.dart';
import '../core/theme/colors.dart';
import '../models/kitchen_models.dart';
import '../widgets/figma_components.dart';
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
    
    if (mounted) {
      setState(() => _syncing = false);
      Navigator.pop(context); // Return to home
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
        child: Padding(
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
              
              SizedBox(
                width: double.infinity,
                child: FigmaPrimaryButton(
                  onPressed: _syncing ? () {} : _handleSync,
                  isLoading: _syncing,
                  text: _syncing ? 'Syncing...' : 'Tare & Sync',
                ),
              ),
              
              SizedBox(height: 16.h),
              
              TextButton(
                onPressed: _syncing ? null : () => Navigator.pop(context),
                child: const Text('Skip for now', style: TextStyle(color: kFigmaCharcoalSoft)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
