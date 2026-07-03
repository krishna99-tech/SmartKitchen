import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'colors.dart';

// ─────────────────────────────────────────────────────────────────────────────
// KitchenOS ThemeData
// Modern Farmhouse / Warm Kitchen-Tech — Figma Design Spec
// Fonts: Fraunces (headings, serif) + Work Sans (body/UI)
// ─────────────────────────────────────────────────────────────────────────────

TextTheme _buildTextTheme(TextTheme base, Color primary, Color secondary) {
  return base.copyWith(
    // Display / Headings → Fraunces
    displayLarge: GoogleFonts.fraunces(
      fontSize: 44, fontWeight: FontWeight.w700,
      color: primary, letterSpacing: -1.5, height: 1.1,
    ),
    displayMedium: GoogleFonts.fraunces(
      fontSize: 36, fontWeight: FontWeight.w700,
      color: primary, letterSpacing: -1.0, height: 1.1,
    ),
    headlineLarge: GoogleFonts.fraunces(
      fontSize: 32, fontWeight: FontWeight.w600,
      color: primary, letterSpacing: -0.8, height: 1.15,
    ),
    headlineMedium: GoogleFonts.fraunces(
      fontSize: 26, fontWeight: FontWeight.w600,
      color: primary, letterSpacing: -0.5, height: 1.2,
    ),
    headlineSmall: GoogleFonts.fraunces(
      fontSize: 22, fontWeight: FontWeight.w600,
      color: primary, letterSpacing: -0.3, height: 1.25,
    ),
    // Title → Work Sans (semi-bold UI text)
    titleLarge: GoogleFonts.workSans(
      fontSize: 20, fontWeight: FontWeight.w700,
      color: primary, letterSpacing: -0.4,
    ),
    titleMedium: GoogleFonts.workSans(
      fontSize: 16, fontWeight: FontWeight.w600,
      color: primary, letterSpacing: -0.2,
    ),
    titleSmall: GoogleFonts.workSans(
      fontSize: 14, fontWeight: FontWeight.w600,
      color: primary, letterSpacing: -0.1,
    ),
    // Body → Work Sans
    bodyLarge: GoogleFonts.workSans(
      fontSize: 15, fontWeight: FontWeight.w400, color: primary,
    ),
    bodyMedium: GoogleFonts.workSans(
      fontSize: 13, fontWeight: FontWeight.w400, color: secondary,
    ),
    bodySmall: GoogleFonts.workSans(
      fontSize: 12, fontWeight: FontWeight.w400, color: secondary,
    ),
    // Label → Work Sans uppercase, letter-spaced
    labelLarge: GoogleFonts.workSans(
      fontSize: 13, fontWeight: FontWeight.w700, color: primary, letterSpacing: 0.2,
    ),
    labelMedium: GoogleFonts.workSans(
      fontSize: 11, fontWeight: FontWeight.w700, color: secondary,
      letterSpacing: 0.8,
    ),
    labelSmall: GoogleFonts.workSans(
      fontSize: 10, fontWeight: FontWeight.w600, color: secondary,
      letterSpacing: 0.8,
    ),
  ).apply(
    // Fallback for any text not explicitly overridden
    fontFamily: GoogleFonts.workSans().fontFamily,
    bodyColor: primary,
    displayColor: primary,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Light Theme — Cream / Terracotta / Sage
// ─────────────────────────────────────────────────────────────────────────────
ThemeData buildLightTheme() {
  final textTheme = _buildTextTheme(
    ThemeData.light().textTheme,
    kFigmaCharcoal,
    kFigmaCharcoalSoft,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.light(
      primary:          kFigmaTerracotta,
      onPrimary:        kFigmaWhite,
      primaryContainer: kFigmaSageLight,
      onPrimaryContainer: kFigmaCharcoal,
      secondary:        kFigmaSage,
      onSecondary:      kFigmaWhite,
      tertiary:         kFigmaGold,
      onTertiary:       kFigmaWhite,
      surface:          kFigmaCream,
      onSurface:        kFigmaCharcoal,
      surfaceContainerHighest: kFigmaCream2,
      error:            kFigmaDanger,
      onError:          kFigmaWhite,
      outline:          kFigmaLine,
      outlineVariant:   kFigmaLine,
    ),
    scaffoldBackgroundColor: kFigmaCream,
    textTheme: textTheme,

    // AppBar
    appBarTheme: AppBarTheme(
      backgroundColor: kFigmaCream,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: kFigmaCharcoal,
      iconTheme: const IconThemeData(color: kFigmaCharcoal, size: 22),
      titleTextStyle: GoogleFonts.fraunces(
        fontSize: 22, fontWeight: FontWeight.w600,
        color: kFigmaCharcoal, letterSpacing: -0.3,
      ),
      centerTitle: false,
    ),

    // Card — cream/white fill, hairline border, 18px radius
    cardTheme: const CardThemeData(
      color: kFigmaWhite,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
        side: BorderSide(color: kFigmaLine, width: 1),
      ),
      margin: EdgeInsets.zero,
    ),

    // ElevatedButton → terracotta, pill, 50px
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: kFigmaTerracotta,
        foregroundColor: kFigmaWhite,
        elevation: 0,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.workSans(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),

    // FilledButton → terracotta
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kFigmaTerracotta,
        foregroundColor: kFigmaWhite,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.workSans(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),

    // OutlinedButton → charcoal outlined
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kFigmaCharcoal,
        side: const BorderSide(color: kFigmaLine, width: 1),
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.workSans(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),

    // TextButton
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: kFigmaCharcoal,
        textStyle: GoogleFonts.workSans(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),

    // Input
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kFigmaCream2,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kFigmaLine),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kFigmaLine),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kFigmaTerracotta, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kFigmaDanger, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kFigmaDanger, width: 1.5),
      ),
      labelStyle: GoogleFonts.workSans(color: kFigmaCharcoalSoft, fontWeight: FontWeight.w500),
      hintStyle: GoogleFonts.workSans(color: kFigmaCharcoalSoft.withValues(alpha: 0.6)),
    ),

    // Divider
    dividerTheme: const DividerThemeData(color: kFigmaLine, thickness: 1, space: 1),

    // Bottom Nav
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: kFigmaWhite,
      selectedItemColor: kFigmaTerracotta,
      unselectedItemColor: kFigmaCharcoalSoft,
      elevation: 0,
      type: BottomNavigationBarType.fixed,
    ),

    // Icon
    iconTheme: const IconThemeData(color: kFigmaCharcoal, size: 22),

    // Chip
    chipTheme: ChipThemeData(
      backgroundColor: kFigmaCream2,
      selectedColor: kFigmaCharcoal,
      labelStyle: GoogleFonts.workSans(fontWeight: FontWeight.w600, fontSize: 13),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: kFigmaLine),
      ),
    ),

    // Dialog
    dialogTheme: DialogThemeData(
      backgroundColor: kFigmaWhite,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titleTextStyle: GoogleFonts.fraunces(
        fontSize: 20, fontWeight: FontWeight.w600, color: kFigmaCharcoal,
      ),
    ),

    // Switch
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? kFigmaWhite : kFigmaCharcoalSoft,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? kFigmaSage : kFigmaLine,
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Dark Theme — Warm Charcoal surfaces
// ─────────────────────────────────────────────────────────────────────────────
ThemeData buildDarkTheme() {
  final textTheme = _buildTextTheme(
    ThemeData.dark().textTheme,
    kFigmaWhite,
    kFigmaCream2,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme.dark(
      primary:          kFigmaTerracotta,
      onPrimary:        kFigmaWhite,
      primaryContainer: kFigmaDarkElevated,
      onPrimaryContainer: kFigmaCream,
      secondary:        kFigmaSage,
      onSecondary:      kFigmaCharcoal,
      tertiary:         kFigmaGold,
      onTertiary:       kFigmaCharcoal,
      surface:          kFigmaDarkBg,
      onSurface:        kFigmaWhite,
      surfaceContainerHighest: kFigmaDarkElevated,
      error:            kFigmaDanger,
      onError:          kFigmaWhite,
      outline:          kFigmaDarkLine,
      outlineVariant:   kFigmaDarkLine,
    ),
    scaffoldBackgroundColor: kFigmaDarkBg,
    textTheme: textTheme,

    appBarTheme: AppBarTheme(
      backgroundColor: kFigmaDarkBg,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: kFigmaWhite,
      iconTheme: const IconThemeData(color: kFigmaWhite, size: 22),
      titleTextStyle: GoogleFonts.fraunces(
        fontSize: 22, fontWeight: FontWeight.w600,
        color: kFigmaWhite, letterSpacing: -0.3,
      ),
      centerTitle: false,
    ),

    cardTheme: const CardThemeData(
      color: kFigmaDarkCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
        side: BorderSide(color: kFigmaDarkLine, width: 1),
      ),
      margin: EdgeInsets.zero,
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: kFigmaTerracotta,
        foregroundColor: kFigmaWhite,
        elevation: 0,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.workSans(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kFigmaTerracotta,
        foregroundColor: kFigmaWhite,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.workSans(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kFigmaWhite,
        side: const BorderSide(color: kFigmaDarkLine, width: 1),
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.workSans(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: kFigmaCream,
        textStyle: GoogleFonts.workSans(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kFigmaDarkElevated,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kFigmaDarkLine),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kFigmaDarkLine),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kFigmaTerracotta, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kFigmaDanger, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kFigmaDanger, width: 1.5),
      ),
      labelStyle: GoogleFonts.workSans(color: kFigmaCream2, fontWeight: FontWeight.w500),
      hintStyle: GoogleFonts.workSans(color: kFigmaCream2.withValues(alpha: 0.5)),
    ),

    dividerTheme: const DividerThemeData(color: kFigmaDarkLine, thickness: 1, space: 1),

    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: kFigmaDarkCard,
      selectedItemColor: kFigmaTerracotta,
      unselectedItemColor: kFigmaCream2,
      elevation: 0,
      type: BottomNavigationBarType.fixed,
    ),

    iconTheme: const IconThemeData(color: kFigmaWhite, size: 22),

    chipTheme: ChipThemeData(
      backgroundColor: kFigmaDarkElevated,
      selectedColor: kFigmaTerracotta,
      labelStyle: GoogleFonts.workSans(fontWeight: FontWeight.w600, fontSize: 13, color: kFigmaWhite),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: kFigmaDarkLine),
      ),
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: kFigmaDarkCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titleTextStyle: GoogleFonts.fraunces(
        fontSize: 20, fontWeight: FontWeight.w600, color: kFigmaWhite,
      ),
    ),

    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? kFigmaWhite : kFigmaCream2,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? kFigmaSage : kFigmaDarkLine,
      ),
    ),
  );
}
