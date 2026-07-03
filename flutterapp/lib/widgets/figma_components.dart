import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/colors.dart';

// ─────────────────────────────────────────────────────────────────────────────
// FigmaCard
// border-radius 18px, 1px hairline kFigmaLine border, white fill, subtle shadow
// ─────────────────────────────────────────────────────────────────────────────

class FigmaCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final double radius;

  const FigmaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.color,
    this.radius = 18,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = color ?? (isDark ? kFigmaDarkCard : kFigmaWhite);
    final border = isDark ? kFigmaDarkLine : kFigmaLine;

    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border, width: 1),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: kFigmaCharcoal.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: child,
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: card);
    }
    return card;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FigmaSecondaryCard  — cream-2 fill (for nested surfaces)
// ─────────────────────────────────────────────────────────────────────────────

class FigmaSecondaryCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const FigmaSecondaryCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return FigmaCard(
      color: isDark ? kFigmaDarkElevated : kFigmaCream2,
      padding: padding,
      radius: 14,
      onTap: onTap,
      child: child,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FigmaPrimaryButton
// Terracotta fill → terracotta-deep on press, cream text, Work Sans 700, 14px radius
// ─────────────────────────────────────────────────────────────────────────────

class FigmaPrimaryButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;

  const FigmaPrimaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
  });

  @override
  State<FigmaPrimaryButton> createState() => _FigmaPrimaryButtonState();
}

class _FigmaPrimaryButtonState extends State<FigmaPrimaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.isLoading ? null : widget.onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeInOut,
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: _pressed ? kFigmaTerraDeep : kFigmaTerracotta,
          borderRadius: BorderRadius.circular(14),
          boxShadow: _pressed
              ? null
              : [
                  BoxShadow(
                    color: kFigmaTerracotta.withValues(alpha: 0.28),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        alignment: Alignment.center,
        child: widget.isLoading
            ? const SizedBox(
                height: 22, width: 22,
                child: CircularProgressIndicator(
                  color: kFigmaWhite, strokeWidth: 2.5,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, color: kFigmaWhite, size: 18),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    widget.text,
                    style: GoogleFonts.workSans(
                      color: kFigmaWhite,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FigmaSecondaryButton  — outlined, charcoal text
// ─────────────────────────────────────────────────────────────────────────────

class FigmaSecondaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;

  const FigmaSecondaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark ? kFigmaDarkLine : kFigmaLine;
    final fg = isDark ? kFigmaWhite : kFigmaCharcoal;

    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border, width: 1.5),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: fg, size: 18),
              const SizedBox(width: 8),
            ],
            Text(
              text,
              style: GoogleFonts.workSans(
                color: fg, fontSize: 15, fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FigmaDangerButton
// ─────────────────────────────────────────────────────────────────────────────

class FigmaDangerButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;

  const FigmaDangerButton({super.key, required this.text, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: kFigmaDanger,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          style: GoogleFonts.workSans(
            color: kFigmaWhite, fontSize: 15, fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FigmaFilterChip
// Spec: charcoal fill when active (pill), outlined when inactive
// ─────────────────────────────────────────────────────────────────────────────

class FigmaFilterChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final IconData? icon;

  const FigmaFilterChip({
    super.key,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeBg = isDark ? kFigmaWhite : kFigmaCharcoal;
    final activeFg = isDark ? kFigmaCharcoal : kFigmaWhite;
    final inactiveFg = isDark ? kFigmaCream2 : kFigmaCharcoalSoft;
    final border = isDark ? kFigmaDarkLine : kFigmaLine;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: isActive ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(50),
          border: Border.all(
            color: isActive ? activeBg : border,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14,
                  color: isActive ? activeFg : inactiveFg),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: GoogleFonts.workSans(
                color: isActive ? activeFg : inactiveFg,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FigmaToggle
// Spec: 42×24px pill, kFigmaSage when on
// ─────────────────────────────────────────────────────────────────────────────

class FigmaToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const FigmaToggle({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final track = value ? kFigmaSage : (isDark ? kFigmaDarkLine : kFigmaLine);

    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInOut,
        width: 42,
        height: 24,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: track,
          borderRadius: BorderRadius.circular(12),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 20,
            height: 20,
            decoration: const BoxDecoration(
              color: kFigmaWhite,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FigmaSettingsRow  — icon circle + title/subtitle + trailing
// ─────────────────────────────────────────────────────────────────────────────

class FigmaSettingsRow extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  const FigmaSettingsRow({
    super.key,
    required this.icon,
    this.iconColor,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconBg = isDark ? kFigmaDarkElevated : kFigmaCream2;
    final ic = iconColor ?? (isDark ? kFigmaWhite : kFigmaCharcoal);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: ic, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.workSans(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: isDark ? kFigmaWhite : kFigmaCharcoal,
                      )),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: GoogleFonts.workSans(
                          fontSize: 12,
                          color: isDark ? kFigmaCream2 : kFigmaCharcoalSoft,
                        )),
                  ]
                ],
              ),
            ),
            const SizedBox(width: 12),
            trailing,
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FigmaBadge  — pill badge with color coding
// ─────────────────────────────────────────────────────────────────────────────

class FigmaBadge extends StatelessWidget {
  final String label;
  final Color color;
  final bool filled;

  const FigmaBadge({
    super.key,
    required this.label,
    required this.color,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? color : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(50),
        border: filled ? null : Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Text(
        label.toUpperCase(),
        style: GoogleFonts.workSans(
          color: filled ? kFigmaWhite : color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FigmaSectionHeader
// ─────────────────────────────────────────────────────────────────────────────

class FigmaSectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const FigmaSectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            title,
            style: GoogleFonts.fraunces(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: isDark ? kFigmaWhite : kFigmaCharcoal,
              letterSpacing: -0.3,
            ),
          ),
          if (action != null && onAction != null)
            GestureDetector(
              onTap: onAction,
              child: Text(
                action!,
                style: GoogleFonts.workSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: kFigmaTerracotta,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
