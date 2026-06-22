import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'colors.dart';

// ─────────────────────────────────────────────────────────────────────────────
// KitchenOS ThemeData — Dark (primary) and Light
// ─────────────────────────────────────────────────────────────────────────────

ThemeData buildDarkTheme() {
  final base = FlexThemeData.dark(
    scheme: FlexScheme.deepPurple,
    surfaceMode: FlexSurfaceMode.levelSurfacesLowScaffold,
    blendLevel: 15,
    subThemesData: const FlexSubThemesData(
      blendOnLevel: 20,
      useTextTheme: true,
      useM2StyleDividerInM3: true,
      defaultRadius: 14.0,
      inputDecoratorIsFilled: true,
      inputDecoratorBorderType: FlexInputBorderType.outline,
      inputDecoratorRadius: 14.0,
      cardRadius: 20.0,
      bottomNavigationBarElevation: 0,
    ),
    colors: FlexSchemeColor(
      primary: kNeonViolet,
      primaryContainer: const Color(0xFF1E1040),
      secondary: kNeonCyan,
      secondaryContainer: const Color(0xFF083040),
      tertiary: kNeonAmber,
      tertiaryContainer: const Color(0xFF402008),
      appBarColor: Colors.transparent,
      error: kNeonRed,
    ),
    visualDensity: FlexColorScheme.comfortablePlatformDensity,
    useMaterial3: true,
    swapLegacyOnMaterial3: true,
    fontFamily: GoogleFonts.inter().fontFamily,
  );

  return base.copyWith(
    scaffoldBackgroundColor: kSurface00,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: kTextPrimDark,
    ),
    cardTheme: base.cardTheme.copyWith(
      color: kSurface01,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFF1E2840), width: 1),
      ),
    ),
    bottomNavigationBarTheme: base.bottomNavigationBarTheme.copyWith(
      backgroundColor: kSurface01,
      selectedItemColor: kNeonViolet,
      unselectedItemColor: kTextSecDark,
    ),
    dividerTheme: const DividerThemeData(color: Color(0xFF1E2840), thickness: 1),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
    }),
    textTheme: GoogleFonts.spaceGroteskTextTheme(base.textTheme).copyWith(
      headlineLarge: GoogleFonts.spaceGrotesk(
        fontSize: 32, fontWeight: FontWeight.w800, color: kTextPrimDark,
        letterSpacing: -0.5,
      ),
      headlineMedium: GoogleFonts.spaceGrotesk(
        fontSize: 24, fontWeight: FontWeight.w700, color: kTextPrimDark,
      ),
      titleLarge: GoogleFonts.spaceGrotesk(
        fontSize: 18, fontWeight: FontWeight.w700, color: kTextPrimDark,
      ),
      titleMedium: GoogleFonts.spaceGrotesk(
        fontSize: 15, fontWeight: FontWeight.w600, color: kTextPrimDark,
      ),
      bodyLarge: GoogleFonts.inter(
        fontSize: 15, color: kTextPrimDark,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 13, color: kTextSecDark,
      ),
      labelSmall: GoogleFonts.inter(
        fontSize: 11, color: kTextSecDark, letterSpacing: 0.5,
      ),
    ),
  );
}

ThemeData buildLightTheme() {
  final base = FlexThemeData.light(
    scheme: FlexScheme.deepPurple,
    surfaceMode: FlexSurfaceMode.levelSurfacesLowScaffold,
    blendLevel: 9,
    subThemesData: const FlexSubThemesData(
      blendOnLevel: 10,
      blendOnColors: false,
      useTextTheme: true,
      useM2StyleDividerInM3: true,
      defaultRadius: 14.0,
      inputDecoratorIsFilled: true,
      inputDecoratorBorderType: FlexInputBorderType.outline,
      inputDecoratorRadius: 14.0,
      cardRadius: 20.0,
      bottomNavigationBarElevation: 0,
    ),
    colors: FlexSchemeColor(
      primary: kNeonViolet,
      primaryContainer: const Color(0xFFEDE9FF),
      secondary: kNeonCyan,
      secondaryContainer: const Color(0xFFE0F7FA),
      tertiary: kNeonAmber,
      tertiaryContainer: const Color(0xFFFFF8E1),
      appBarColor: Colors.transparent,
      error: kNeonRed,
    ),
    visualDensity: FlexColorScheme.comfortablePlatformDensity,
    useMaterial3: true,
    swapLegacyOnMaterial3: true,
    fontFamily: GoogleFonts.inter().fontFamily,
  );

  return base.copyWith(
    scaffoldBackgroundColor: kLightBg,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: kTextPrimLight,
    ),
    cardTheme: base.cardTheme.copyWith(
      color: kLightCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFE8E4FF), width: 1),
      ),
    ),
    bottomNavigationBarTheme: base.bottomNavigationBarTheme.copyWith(
      backgroundColor: kLightCard,
      selectedItemColor: kNeonViolet,
      unselectedItemColor: kTextSecLight,
    ),
    textTheme: GoogleFonts.spaceGroteskTextTheme(base.textTheme).apply(
      bodyColor: kTextPrimLight,
      displayColor: kTextPrimLight,
    ),
  );
}
