import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';


class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..forward();

  Animation<double> _iv(double a, double b, [Curve curve = Curves.easeOut]) =>
      CurvedAnimation(parent: _c, curve: Interval(a, b, curve: curve));

  // Logo animation removed to seamlessly match the static native splash screen
  late final _textFade = _iv(0.2, 0.45);
  late final _textSlide = Tween<Offset>(
    begin: const Offset(0, 0.3),
    end: Offset.zero,
  ).animate(_iv(0.2, 0.45));
  late final _progress = _iv(0.25, 1.0, Curves.easeInOut);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0F3D2E), Color(0xFF1F7A55)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 3),

              // Logo (Static to match native splash handoff)
              Container(
                width: 120.w,
                height: 120.w,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(32.r),
                ),
                child: Icon(
                  Icons.soup_kitchen_rounded,
                  size: 64.sp,
                  color: const Color(0xFF1F7A55),
                ),
              ),
              SizedBox(height: 28.h),

              // Title + tagline
              FadeTransition(
                opacity: _textFade,
                child: SlideTransition(
                  position: _textSlide,
                  child: Column(
                    children: [
                      Text(
                        'KitchenOS',
                        style: GoogleFonts.inter(
                          fontSize: 32.sp,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        'Monitor your daily kitchen essentials',
                        style: GoogleFonts.inter(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 40.h),

              // Utility icons (stagger each with its own Interval)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const _UtilityChip(Icons.inventory_2_rounded, 'Inventory', Color(0xFF7DD3FC)),
                  SizedBox(width: 10.w),
                  const _UtilityChip(Icons.kitchen_rounded, 'Smart Scales', Color(0xFFFDBA74)),
                  SizedBox(width: 10.w),
                  const _UtilityChip(Icons.analytics_rounded, 'Analytics', Color(0xFFFDE047)),
                ],
              ),

              const Spacer(flex: 4),

              // Loader
              AnimatedBuilder(
                animation: _progress,
                builder: (_, __) => ClipRRect(
                  borderRadius: BorderRadius.circular(3.r),
                  child: SizedBox(
                    width: 120.w,
                    height: 6.h,
                    child: LinearProgressIndicator(
                      value: _progress.value,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      valueColor: const AlwaysStoppedAnimation(Color(0xFFFFB84D)),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 20.h),
              Text(
                'Powered by PadmiSmartVentures.Pvt.Ltd.',
                style: GoogleFonts.inter(fontSize: 12.sp, color: Colors.white.withValues(alpha: 0.6), fontWeight: FontWeight.w500),
              ),
              SizedBox(height: 4.h),
              Text(
                'v1.0.0',
                style: GoogleFonts.inter(fontSize: 10.sp, color: Colors.white.withValues(alpha: 0.4)),
              ),
              SizedBox(height: 16.h),
            ],
          ),
        ),
      ),
    );
  }
}

class _UtilityChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _UtilityChip(this.icon, this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 56.w,
          height: 56.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.12),
          ),
          child: Icon(icon, size: 24.sp, color: color),
        ),
        SizedBox(height: 8.h),
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 11.sp, color: Colors.white.withValues(alpha: 0.7)),
        ),
      ],
    );
  }
}
