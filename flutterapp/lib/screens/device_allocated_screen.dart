import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../core/theme/colors.dart';
import '../widgets/figma_components.dart';

class DeviceAllocatedScreen extends StatelessWidget {
  const DeviceAllocatedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? kFigmaDarkBg : kFigmaCream,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close, color: isDark ? kFigmaWhite : kFigmaCharcoal),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120.w,
                height: 120.w,
                decoration: BoxDecoration(
                  color: isDark ? kFigmaTerracotta.withValues(alpha: 0.2) : kFigmaTerracotta.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.lock_person_rounded, size: 60.sp, color: kFigmaTerracotta),
              ),
              SizedBox(height: 32.h),
              Text(
                'Device Already Owned',
                style: TextStyle(
                  fontSize: 24.sp,
                  fontWeight: FontWeight.w800,
                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 16.h),
              Text(
                'This smart scale is currently registered to another user.\n\nTo pair this device, the current owner must unpair it from their account first, or you must factory reset the device.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16.sp,
                  color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                  height: 1.5,
                ),
              ),
              SizedBox(height: 48.h),
              SizedBox(
                width: double.infinity,
                child: FigmaPrimaryButton(
                  text: 'Got it',
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
