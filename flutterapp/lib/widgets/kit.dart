import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/theme/colors.dart';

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
    this.padding = const EdgeInsets.all(16),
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
            padding: padding,
            decoration: BoxDecoration(
              gradient: gradient,
              color: gradient == null ? bg : null,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: border, width: 1),
            ),
            child: child,
          ),
        ),
      ),
    );

    if (onTap != null) {
      card = GestureDetector(onTap: onTap, child: card);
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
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
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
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
    this.height = 6,
    this.radius = 4,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? kNeonViolet;
    return LayoutBuilder(builder: (ctx, constraints) {
      return Stack(
        children: [
          Container(
            height: height,
            decoration: BoxDecoration(
              color: c.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(radius),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            height: height,
            width: constraints.maxWidth * fraction.clamp(0.0, 1.0),
            decoration: BoxDecoration(
              color: c,
              borderRadius: BorderRadius.circular(radius),
              boxShadow: [
                BoxShadow(
                  color: c.withValues(alpha: 0.4),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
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
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ShimmerBlock(height: 100, radius: 20),
          const SizedBox(height: 16),
          Row(children: const [
            Expanded(child: ShimmerBlock(height: 120, radius: 20)),
            SizedBox(width: 12),
            Expanded(child: ShimmerBlock(height: 120, radius: 20)),
          ]),
          const SizedBox(height: 12),
          Row(children: const [
            Expanded(child: ShimmerBlock(height: 120, radius: 20)),
            SizedBox(width: 12),
            Expanded(child: ShimmerBlock(height: 120, radius: 20)),
          ]),
          const SizedBox(height: 16),
          const ShimmerBlock(height: 80, radius: 16),
          const SizedBox(height: 12),
          const ShimmerBlock(height: 80, radius: 16),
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
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.color,
          boxShadow: [
            BoxShadow(
              color: widget.color.withValues(alpha: _ctrl.value * 0.7),
              blurRadius: widget.size * 1.5,
              spreadRadius: widget.size * 0.3 * _ctrl.value,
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
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: cs.onSurfaceVariant.withValues(alpha: 0.4)),
            const SizedBox(height: 20),
            Text(title,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(subtitle,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center),
            if (onAction != null) ...[
              const SizedBox(height: 24),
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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                    )),
                const SizedBox(height: 4),
                Text(subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 13,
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
