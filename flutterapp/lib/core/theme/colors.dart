/// KitchenOS Color System
/// Modern Farmhouse / Warm Kitchen-Tech — Figma Design Spec
library;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Figma Design Tokens — Light (Primary) - Vibrant Accents with Original Backgrounds
// ─────────────────────────────────────────────────────────────────────────────
const Color kFigmaCream = Color(0xFFF7F1E6); // Primary background
const Color kFigmaCream2 = Color(0xFFEFE6D4); // Secondary surface / cards
const Color kFigmaWhite = Color(0xFFFFFDF9); // Card surface
const Color kFigmaLine = Color(0xFFE2D8C3); // Borders / dividers

const Color kFigmaCharcoal = Color(0xFF2A2521); // Primary text
const Color kFigmaCharcoalSoft = Color(0xFF524A42); // Secondary text

const Color kFigmaTerracotta = Color(0xFFFF5432); // Vibrant coral / orange-red
const Color kFigmaTerraDeep = Color(0xFFE03C1F); // Hover / emphasis

const Color kFigmaSage = Color(0xFF23D160); // Bright vibrant green
const Color kFigmaSageLight = Color(0xFFE5F9ED); // Success surface

const Color kFigmaGold = Color(0xFFFFC800); // Bright punchy yellow-gold

const Color kFigmaDanger = Color(0xFFFF2B4A); // Vibrant pinkish-red

// ─────────────────────────────────────────────────────────────────────────────
// Figma Dark Mode Surfaces
// ─────────────────────────────────────────────────────────────────────────────
const Color kFigmaDarkBg = Color(0xFF1E1A17); // App background (dark)
const Color kFigmaDarkCard = Color(0xFF2A2521); // Card surface (dark) = charcoal
const Color kFigmaDarkElevated = Color(0xFF332D28); // Elevated surface (dark)
const Color kFigmaDarkLine = Color(0xFF3D3530); // Borders in dark mode

// ─────────────────────────────────────────────────────────────────────────────
// Legacy Cupertino / Apple Tokens (kept for backward compat)
// ─────────────────────────────────────────────────────────────────────────────
const Color kAppleBlue = Color(0xFF007AFF);
const Color kAppleBlueDark = Color(0xFF0A84FF);

const Color kCupertinoWhite = Color(0xFFFFFFFF);
const Color kCupertinoLightGrey = Color(0xFFF2F2F7);
const Color kCupertinoMidGrey = Color(0xFFE5E5EA);
const Color kCupertinoDarkGrey = Color(0xFF8E8E93);

const Color kCupertinoTrueBlack = Color(0xFF000000);
const Color kCupertinoDarkElevated = Color(0xFF1C1C1E);
const Color kCupertinoDarkMidGrey = Color(0xFF3A3A3C);
const Color kCupertinoDarkLightGrey = Color(0xFF98989D);

// Text tokens (legacy)
const Color kTextPrimLight = Color(0xFF000000);
const Color kTextSecLight = Color(0xFF8E8E93);
const Color kTextPrimDark = Color(0xFFFFFFFF);
const Color kTextSecDark = Color(0xFF98989D);

// ─────────────────────────────────────────────────────────────────────────────
// Semantic Colors — map to Figma equivalents
// ─────────────────────────────────────────────────────────────────────────────
const Color kHealthGood = kFigmaSage;
const Color kHealthWarn = kFigmaGold;
const Color kHealthExceeded = kFigmaDanger;

const Color kStockOk = kFigmaSage;
const Color kStockLow = kFigmaGold;
const Color kStockCritical = kFigmaDanger;

// ─────────────────────────────────────────────────────────────────────────────
// Glassmorphism
// ─────────────────────────────────────────────────────────────────────────────
const Color kGlassWhite = Color(0xB3FFFFFF);
const Color kGlassBlack = Color(0xB30F1115);

// ─────────────────────────────────────────────────────────────────────────────
// Material Accent Palette — vibrant tech tones
// ─────────────────────────────────────────────────────────────────────────────
const List<Color> kMaterialAccents = [
  kFigmaTerracotta,
  kFigmaSage,
  kFigmaGold,
  Color(0xFF3273F6), // Bright Blue
  Color(0xFF9D34F9), // Vibrant Purple
  Color(0xFFFF308E), // Neon Pink
];

Color cupertinoMaterialAccent(int i) =>
    kMaterialAccents[i % kMaterialAccents.length];

Color figmaMaterialAccent(int i) =>
    kMaterialAccents[i % kMaterialAccents.length];

// ─────────────────────────────────────────────────────────────────────────────
// Global Typography Standards — Consistent Header Title Styles
// ─────────────────────────────────────────────────────────────────────────────
TextStyle kPageHeaderStyle({required bool isDark, double fontSize = 22}) {
  return GoogleFonts.fraunces(
    fontSize: fontSize,
    fontWeight: FontWeight.w700,
    color: isDark ? kFigmaWhite : kFigmaCharcoal,
    letterSpacing: -0.5,
  );
}

TextStyle kSectionHeaderStyle({required bool isDark, double fontSize = 18}) {
  return GoogleFonts.fraunces(
    fontSize: fontSize,
    fontWeight: FontWeight.w700,
    color: isDark ? kFigmaWhite : kFigmaCharcoal,
    letterSpacing: -0.3,
  );
}
