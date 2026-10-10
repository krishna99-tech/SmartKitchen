import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../core/theme/colors.dart';

class FeatureUnderDevelopmentScreen extends StatelessWidget {
  final String title;
  final String subtitle;
  final String featureDescription;
  final IconData icon;
  final Color accentColor;
  final String expectedVersion;

  const FeatureUnderDevelopmentScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.featureDescription,
    required this.icon,
    this.accentColor = kFigmaTerracotta,
    this.expectedVersion = 'v2.5.0',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? kFigmaWhite : kFigmaCharcoal),
        title: Text(
          title,
          style: GoogleFonts.fraunces(
            fontSize: 20.sp,
            fontWeight: FontWeight.w700,
            color: isDark ? kFigmaWhite : kFigmaCharcoal,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Spacer(flex: 1),

              // ── Animated Hero Icon ─────────────────────────────────
              Center(
                child: Container(
                  width: 110.w,
                  height: 110.w,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      icon,
                      size: 52.sp,
                      color: accentColor,
                    ),
                  ),
                ),
              ).animate().scale(duration: 500.ms, curve: Curves.easeOutBack),

              SizedBox(height: 28.h),

              // ── Under Development Tag ──────────────────────────────
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: kFigmaGold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(color: kFigmaGold.withValues(alpha: 0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.construction_rounded, size: 14.sp, color: kFigmaGold),
                    SizedBox(width: 6.w),
                    Text(
                      'UNDER ACTIVE DEVELOPMENT',
                      style: GoogleFonts.workSans(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w800,
                        color: kFigmaGold,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ).animate().fade(delay: 150.ms).scale(),

              SizedBox(height: 20.h),

              // ── Title & Subtitle ───────────────────────────────────
              Text(
                title,
                textAlign: TextAlign.center,
                style: GoogleFonts.fraunces(
                  fontSize: 26.sp,
                  fontWeight: FontWeight.w800,
                  color: isDark ? kFigmaWhite : kFigmaCharcoal,
                  letterSpacing: -0.5,
                ),
              ).animate().fade(delay: 200.ms).slideY(begin: 0.15),

              SizedBox(height: 8.h),

              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: GoogleFonts.workSans(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w600,
                  color: accentColor,
                ),
              ).animate().fade(delay: 250.ms).slideY(begin: 0.15),

              SizedBox(height: 16.h),

              // ── Description Card ───────────────────────────────────
              Container(
                padding: EdgeInsets.all(18.w),
                decoration: BoxDecoration(
                  color: isDark ? kFigmaDarkCard : kFigmaCream2,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine),
                ),
                child: Text(
                  featureDescription,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.workSans(
                    fontSize: 13.sp,
                    height: 1.5,
                    color: isDark ? kFigmaCream2.withValues(alpha: 0.8) : kFigmaCharcoalSoft,
                  ),
                ),
              ).animate().fade(delay: 300.ms).slideY(begin: 0.1),

              SizedBox(height: 24.h),

              // ── Release Target Pill ────────────────────────────────
              Text(
                'Expected release in KitchenOS $expectedVersion',
                style: GoogleFonts.workSans(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: (isDark ? kFigmaCream2 : kFigmaCharcoalSoft).withValues(alpha: 0.6),
                ),
              ).animate().fade(delay: 350.ms),

              const Spacer(flex: 2),

              // ── Back Button ────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: kFigmaWhite,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'Got It',
                    style: GoogleFonts.workSans(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ).animate().fade(delay: 400.ms).slideY(begin: 0.2),

              SizedBox(height: 16.h),
            ],
          ),
        ),
      ),
    );
  }
}
