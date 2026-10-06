import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/colors.dart';
import 'figma_components.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

// ─────────────────────────────────────────────────────────────────────────────
// GlassCard — warm farmhouse glassmorphism
// ─────────────────────────────────────────────────────────────────────────────

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? borderColor;
  final double? width;
  final double? height;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius = 20,
    this.borderColor,
    this.width,
    this.height,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget card = ClipRRect(
      borderRadius: BorderRadius.circular(radius.r),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: width,
          height: height,
          padding: padding == EdgeInsets.zero ? EdgeInsets.all(20.w) : padding,
          decoration: BoxDecoration(
            color: isDark
                ? kFigmaDarkCard.withValues(alpha: 0.85)
                : kFigmaWhite.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(radius.r),
            border: Border.all(
              color: borderColor ??
                  (isDark
                      ? kFigmaDarkLine.withValues(alpha: 0.7)
                      : kFigmaLine.withValues(alpha: 0.7)),
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );

    if (onTap != null) {
      card = GestureDetector(onTap: onTap, child: card);
    }
    return card;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// NeonBadge  → now FigmaBadge-style warm pill
// ─────────────────────────────────────────────────────────────────────────────

class NeonBadge extends StatelessWidget {
  final String label;
  final Color color;

  const NeonBadge({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30.r),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1),
      ),
      child: Text(
        label.toUpperCase(),
        style: GoogleFonts.workSans(
          color: color,
          fontSize: 10.sp,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ArcProgress — terracotta progress, kFigmaLine track
// ─────────────────────────────────────────────────────────────────────────────

class ArcProgress extends StatelessWidget {
  final double fraction;
  final double size;
  final double strokeWidth;
  final Color trackColor;
  final List<Color> progressColors;
  final Widget? center;

  const ArcProgress({
    super.key,
    required this.fraction,
    this.size = 80,
    this.strokeWidth = 8,
    this.trackColor = kFigmaLine,
    this.progressColors = const [kFigmaTerracotta, kFigmaTerraDeep],
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    final s = size.w;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: s,
      height: s,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(s, s),
            painter: _ArcPainter(
              fraction: fraction.clamp(0.0, 1.0),
              strokeWidth: strokeWidth,
              trackColor: isDark ? kFigmaDarkLine : trackColor,
              progressColors: progressColors,
            ),
          ),
          if (center != null) center!,
        ],
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final double fraction;
  final double strokeWidth;
  final Color trackColor;
  final List<Color> progressColors;

  _ArcPainter({
    required this.fraction,
    required this.strokeWidth,
    required this.trackColor,
    required this.progressColors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
        strokeWidth / 2, strokeWidth / 2,
        size.width - strokeWidth, size.height - strokeWidth);

    canvas.drawArc(
      rect, -math.pi / 2, 2 * math.pi, false,
      Paint()
        ..color = trackColor
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    if (fraction <= 0) return;

    final paint = Paint()
      ..shader = SweepGradient(
        colors: progressColors,
        startAngle: 0,
        endAngle: 2 * math.pi,
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(rect)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * fraction, false, paint);
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.fraction != fraction || old.progressColors != progressColors;
}

// ─────────────────────────────────────────────────────────────────────────────
// KProgressBar — terracotta fill, cream2 track
// ─────────────────────────────────────────────────────────────────────────────

class KProgressBar extends StatelessWidget {
  final double fraction;
  final Color? color;
  final double height;
  final double radius;

  const KProgressBar({
    super.key,
    required this.fraction,
    this.color,
    this.height = 8,
    this.radius = 4,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? kFigmaTerracotta;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final track = isDark ? kFigmaDarkLine : kFigmaLine;

    return LayoutBuilder(builder: (ctx, constraints) {
      final liquidWidth = constraints.maxWidth * fraction.clamp(0.0, 1.0);
      return Stack(
        children: [
          Container(
            height: height.h,
            width: double.infinity,
            decoration: BoxDecoration(
              color: track,
              borderRadius: BorderRadius.circular(radius.r),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            height: height.h,
            width: liquidWidth,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius.r),
              color: c,
            ),
          ),
        ],
      );
    });
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// LiquidBowl — warm farmhouse liquid animation
// ─────────────────────────────────────────────────────────────────────────────

class LiquidBowl extends StatefulWidget {
  final double fraction;
  final Color color;
  final double size;
  final Widget? child;

  const LiquidBowl({
    super.key,
    required this.fraction,
    required this.color,
    this.size = 60,
    this.child,
  });

  @override
  State<LiquidBowl> createState() => _LiquidBowlState();
}

class _LiquidBowlState extends State<LiquidBowl>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
            vsync: this, duration: const Duration(milliseconds: 2000))
        ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size.w;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDark ? kFigmaDarkLine : kFigmaLine,
      ),
      child: Stack(
        children: [
          ClipOval(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (ctx, _) {
                return CustomPaint(
                  painter: _LiquidPainter(
                    fraction: widget.fraction.clamp(0.0, 1.0),
                    color: widget.color,
                    phase: _ctrl.value * 2 * math.pi,
                  ),
                  size: Size(s, s),
                );
              },
            ),
          ),
          if (widget.child != null) Center(child: widget.child!),
        ],
      ),
    );
  }
}

class _LiquidPainter extends CustomPainter {
  final double fraction;
  final Color color;
  final double phase;

  _LiquidPainter(
      {required this.fraction, required this.color, required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    if (fraction <= 0) return;

    final paint1 = Paint()
      ..color = color.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    final paint2 = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;

    final baseHeight = size.height * (1 - fraction);
    final amplitude = size.height * 0.045;

    final path1 = Path();
    path1.moveTo(0, size.height);
    for (double i = 0; i <= size.width; i += 2) {
      path1.lineTo(
          i,
          baseHeight +
              math.sin((i / size.width * 2 * math.pi) + phase + math.pi) *
                  amplitude);
    }
    path1.lineTo(size.width, size.height);
    path1.close();
    canvas.drawPath(path1, paint1);

    final path2 = Path();
    path2.moveTo(0, size.height);
    for (double i = 0; i <= size.width; i += 2) {
      path2.lineTo(
          i,
          baseHeight +
              math.sin((i / size.width * 2 * math.pi) + phase) * amplitude);
    }
    path2.lineTo(size.width, size.height);
    path2.close();
    canvas.drawPath(path2, paint2);
  }

  @override
  bool shouldRepaint(_LiquidPainter old) =>
      fraction != old.fraction || color != old.color || phase != old.phase;
}

// ─────────────────────────────────────────────────────────────────────────────
// ShimmerBlock — warm cream shimmer
// ─────────────────────────────────────────────────────────────────────────────

class ShimmerBlock extends StatefulWidget {
  final double width;
  final double height;
  final double radius;

  const ShimmerBlock({
    super.key,
    this.width = double.infinity,
    this.height = 60,
    this.radius = 16,
  });

  @override
  State<ShimmerBlock> createState() => _ShimmerBlockState();
}

class _ShimmerBlockState extends State<ShimmerBlock>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    _anim = Tween<double>(begin: -1.5, end: 2.5).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark ? kFigmaDarkCard : kFigmaCream2;
    final shine = isDark ? kFigmaDarkElevated : kFigmaLine;

    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width:
            widget.width == double.infinity ? double.infinity : widget.width.w,
        height: widget.height.h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius.r),
          gradient: LinearGradient(
            begin: Alignment(_anim.value - 1, 0),
            end: Alignment(_anim.value, 0),
            colors: [base, shine, base],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DashboardSkeleton
// ─────────────────────────────────────────────────────────────────────────────

class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(20.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerBlock(height: 90.h, radius: 18.r),
          SizedBox(height: 16.h),
          Row(children: [
            Expanded(child: ShimmerBlock(height: 110.h, radius: 18.r)),
            SizedBox(width: 12.w),
            Expanded(child: ShimmerBlock(height: 110.h, radius: 18.r)),
            SizedBox(width: 12.w),
            Expanded(child: ShimmerBlock(height: 110.h, radius: 18.r)),
            SizedBox(width: 12.w),
            Expanded(child: ShimmerBlock(height: 110.h, radius: 18.r)),
          ]),
          SizedBox(height: 16.h),
          ShimmerBlock(height: 140.h, radius: 18.r),
          SizedBox(height: 12.h),
          ShimmerBlock(height: 140.h, radius: 18.r),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// LiveDot — terracotta pulsing indicator
// ─────────────────────────────────────────────────────────────────────────────

class LiveDot extends StatefulWidget {
  final Color color;
  final double size;

  const LiveDot({super.key, this.color = kFigmaTerracotta, this.size = 8});

  @override
  State<LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<LiveDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size.w;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.color,
          boxShadow: [
            BoxShadow(
              color: widget.color.withValues(alpha: _ctrl.value * 0.55),
              blurRadius: s * 2,
              spreadRadius: s * 0.25 * _ctrl.value,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// EmptyState — warm farmhouse illustration
// ─────────────────────────────────────────────────────────────────────────────

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onAction;
  final String? actionLabel;
  final VoidCallback? onSecondaryAction;
  final String? secondaryActionLabel;
  final bool showIconBorder;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onAction,
    this.actionLabel,
    this.onSecondaryAction,
    this.secondaryActionLabel,
    this.showIconBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconColor = isDark ? kFigmaCream2 : kFigmaLine;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(40.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88.w,
              height: 88.w,
              decoration: BoxDecoration(
                color: showIconBorder ? (isDark ? kFigmaDarkElevated : kFigmaCream2) : Colors.transparent,
                shape: BoxShape.circle,
                border: showIconBorder ? Border.all(color: isDark ? kFigmaDarkLine : kFigmaLine) : null,
              ),
              child: Icon(icon, size: 40.sp, color: iconColor),
            ),
            SizedBox(height: 24.h),
            Text(
              title,
              style: GoogleFonts.fraunces(
                fontSize: 22.sp,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.3,
                color: isDark ? kFigmaWhite : kFigmaCharcoal,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            Text(
              subtitle,
              style: GoogleFonts.workSans(
                fontSize: 14.sp,
                color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            if (onAction != null) ...[
              SizedBox(height: 32.h),
              FigmaPrimaryButton(
                onPressed: onAction!,
                text: actionLabel ?? 'Retry',
              ),
            ],
            if (onSecondaryAction != null) ...[
              SizedBox(height: 12.h),
              FigmaSecondaryButton(
                onPressed: onSecondaryAction!,
                text: secondaryActionLabel ?? 'Cancel',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// GradientBanner — warm terracotta banner
// ─────────────────────────────────────────────────────────────────────────────

class GradientBanner extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Color> colors;
  final Widget? trailing;

  const GradientBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.colors,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(24.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors.length >= 2
              ? colors
              : [kFigmaTerracotta, kFigmaTerraDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.fraunces(
                    color: kFigmaWhite,
                    fontWeight: FontWeight.w600,
                    fontSize: 22.sp,
                    letterSpacing: -0.5,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  subtitle,
                  style: GoogleFonts.workSans(
                    color: kFigmaWhite.withValues(alpha: 0.9),
                    fontSize: 14.sp,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
