import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/colors.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Glassmorphic card container used throughout KitchenOS
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? borderColor;
  final Gradient? gradient;
  final double? width;
  final double? height;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius = 20,
    this.borderColor,
    this.gradient,
    this.width,
    this.height,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.08)
            : const Color(0xFFE0DCFF));
    final bg = isDark
        ? Colors.white.withValues(alpha: 0.04)
        : Colors.white.withValues(alpha: 0.7);

    Widget card = Material(
      type: MaterialType.transparency,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            width: width,
            height: height,
            padding: padding == EdgeInsets.zero ? EdgeInsets.all(16.w) : padding,
            decoration: BoxDecoration(
              gradient: gradient,
              color: gradient == null ? bg : null,
              borderRadius: BorderRadius.circular(radius.r),
              border: Border.all(color: border, width: 1.w),
            ),
            child: child,
          ),
        ),
      ),
    );

    if (onTap != null) {
      card = Semantics(
        button: true,
        enabled: true,
        child: GestureDetector(onTap: onTap, child: card),
      );
    }
    return card;
  }
}

/// Neon-glowing accent pill badge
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
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Semantics(
        label: 'Badge: $label',
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 11.sp,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }
}

/// Circular progress arc with gradient
class ArcProgress extends StatelessWidget {
  final double fraction; // 0–1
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
    this.trackColor = const Color(0xFF1E2840),
    this.progressColors = const [kNeonViolet, kNeonCyan],
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    final s = size.w;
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
              trackColor: trackColor,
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

    // Track
    canvas.drawArc(
      rect, -3.14 / 2, 2 * 3.14, false,
      Paint()
        ..color = trackColor
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    if (fraction <= 0) return;

    // Progress (gradient)
    final paint = Paint()
      ..shader = SweepGradient(
        colors: progressColors,
        startAngle: 0,
        endAngle: 2 * 3.14159,
        transform: const GradientRotation(-3.14159 / 2),
      ).createShader(rect)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -3.14 / 2, 2 * 3.14 * fraction, false, paint);
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.fraction != fraction ||
      old.progressColors != progressColors;
}

/// Linear progress bar with rounded ends
class KProgressBar extends StatelessWidget {
  final double fraction;
  final Color? color;
  final double height;
  final double radius;

  const KProgressBar({
    super.key,
    required this.fraction,
    this.color,
    this.height = 18,
    this.radius = 18,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? kNeonViolet;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final h = height.h;
    final r = radius.r;

    return LayoutBuilder(builder: (ctx, constraints) {
      final liquidWidth = constraints.maxWidth * fraction.clamp(0.0, 1.0);
      
      return Stack(
        children: [
          // ── Glass Tube (Empty Backing) ──
          Container(
            height: h,
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(r),
              border: Border.all(
                color: isDark ? Colors.white.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.1),
                width: 1.5,
              ),
            ),
          ),
          
          // ── Liquid Fill ──
          AnimatedContainer(
            duration: const Duration(milliseconds: 1400),
            curve: Curves.elasticOut, // Elastic bounce to simulate liquid sloshing
            height: h,
            width: liquidWidth,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r),
              gradient: LinearGradient(
                colors: [
                  c.withValues(alpha: 0.6),
                  c,
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: c.withValues(alpha: 0.5),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Top white reflection (liquid gloss)
                Positioned(
                  top: 2.h,
                  left: 6.w,
                  right: 12.w,
                  height: h * 0.3,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                  ),
                ),
                // Liquid surface meniscus highlight
                if (liquidWidth > 16.w)
                  Positioned(
                    right: 2.w,
                    top: 2.h,
                    bottom: 2.h,
                    width: 4.w,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          
          // ── Overlaid Glass Glare (3D Cylinder lighting) ──
          Container(
            height: h,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r),
              gradient: LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.25),
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.15),
                ],
                stops: const [0.0, 0.4, 1.0],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      );
    });
  }
}

/// A 3D glass bowl filled with animated liquid waves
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

class _LiquidBowlState extends State<LiquidBowl> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = widget.size.w;
    
    return Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.15) : Colors.black.withValues(alpha: 0.1),
          width: 2.w,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          // The liquid wave animation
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
          
          // Glass Glare (3D sphere effect)
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.4),
                  Colors.white.withValues(alpha: 0.0),
                ],
                center: const Alignment(-0.3, -0.5),
                radius: 0.8,
              ),
            ),
          ),
          
          if (widget.child != null)
            Center(child: widget.child!),
          
          // Glossy highlight top-left
          Positioned(
            top: s * 0.05,
            left: s * 0.1,
            width: s * 0.4,
            height: s * 0.25,
            child: Transform.rotate(
              angle: -0.6,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(s),
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.6),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LiquidPainter extends CustomPainter {
  final double fraction;
  final Color color;
  final double phase;

  _LiquidPainter({required this.fraction, required this.color, required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    if (fraction <= 0) return;

    final paint1 = Paint()
      ..color = color.withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;
      
    final paint2 = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // We add a tiny offset so at fraction 0 or 1 it doesn't clip awkwardly, but it looks fine natively
    final baseHeight = size.height * (1 - fraction);
    final amplitude = size.height * 0.06;

    // Draw back wave (offset by Pi)
    final path1 = Path();
    path1.moveTo(0, size.height);
    for (double i = 0; i <= size.width; i += 2) {
      path1.lineTo(i, baseHeight + math.sin((i / size.width * 2 * math.pi) + phase + math.pi) * amplitude);
    }
    path1.lineTo(size.width, size.height);
    path1.close();
    canvas.drawPath(path1, paint1);

    // Draw front wave
    final path2 = Path();
    path2.moveTo(0, size.height);
    for (double i = 0; i <= size.width; i += 2) {
      path2.lineTo(i, baseHeight + math.sin((i / size.width * 2 * math.pi) + phase) * amplitude);
    }
    path2.lineTo(size.width, size.height);
    path2.close();
    canvas.drawPath(path2, paint2);
  }

  @override
  bool shouldRepaint(_LiquidPainter old) => fraction != old.fraction || color != old.color || phase != old.phase;
}

/// Shimmer loading placeholder block
class ShimmerBlock extends StatefulWidget {
  final double width;
  final double height;
  final double radius;

  const ShimmerBlock({
    super.key,
    this.width = double.infinity,
    this.height = 60,
    this.radius = 12,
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
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _anim = Tween<double>(begin: -1, end: 2).animate(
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
    final base = isDark ? kSurface02 : const Color(0xFFE8E4FF);
    final shine = isDark ? kSurface03 : Colors.white;

    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width: widget.width == double.infinity ? double.infinity : widget.width.w,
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

/// Full-page loading skeleton for dashboard
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(20.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerBlock(height: 100.h, radius: 20.r),
          SizedBox(height: 16.h),
          Row(children: [
            Expanded(child: ShimmerBlock(height: 120.h, radius: 20.r)),
            SizedBox(width: 12.w),
            Expanded(child: ShimmerBlock(height: 120.h, radius: 20.r)),
          ]),
          SizedBox(height: 12.h),
          Row(children: [
            Expanded(child: ShimmerBlock(height: 120.h, radius: 20.r)),
            SizedBox(width: 12.w),
            Expanded(child: ShimmerBlock(height: 120.h, radius: 20.r)),
          ]),
          SizedBox(height: 16.h),
          ShimmerBlock(height: 80.h, radius: 16.r),
          SizedBox(height: 12.h),
          ShimmerBlock(height: 80.h, radius: 16.r),
        ],
      ),
    );
  }
}

/// Pulsing live indicator dot
class LiveDot extends StatefulWidget {
  final Color color;
  final double size;

  const LiveDot({super.key, this.color = kNeonGreen, this.size = 10});

  @override
  State<LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<LiveDot> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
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
              color: widget.color.withValues(alpha: _ctrl.value * 0.7),
              blurRadius: s * 1.5,
              spreadRadius: s * 0.3 * _ctrl.value,
            ),
          ],
        ),
      ),
    );
  }
}

/// Empty state illustration
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onAction;
  final String? actionLabel;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onAction,
    this.actionLabel,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(40.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64.sp, color: cs.onSurfaceVariant.withValues(alpha: 0.4)),
            SizedBox(height: 20.h),
            Text(title,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center),
            SizedBox(height: 8.h),
            Text(subtitle,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center),
            if (onAction != null) ...[
              SizedBox(height: 24.h),
              FilledButton(onPressed: onAction, child: Text(actionLabel ?? 'Retry')),
            ],
          ],
        ),
      ),
    );
  }
}

/// Gradient header banner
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
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 20.sp,
                    )),
                SizedBox(height: 4.h),
                Text(subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 13.sp,
                    )),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
