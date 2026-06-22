/// KitchenOS Color System
/// Deep dark with neon violet + cyan + amber accents
library;

import 'package:flutter/material.dart';

// Brand
const Color kNeonViolet = Color(0xFF7C3AED);
const Color kNeonCyan   = Color(0xFF06B6D4);
const Color kNeonAmber  = Color(0xFFF59E0B);
const Color kNeonGreen  = Color(0xFF10B981);
const Color kNeonRed    = Color(0xFFEF4444);

// Dark surfaces
const Color kSurface00  = Color(0xFF080B14); // deepest bg
const Color kSurface01  = Color(0xFF0F1524); // cards
const Color kSurface02  = Color(0xFF161D30); // elevated cards
const Color kSurface03  = Color(0xFF1E2840); // input / divider area

// Light surfaces  
const Color kLightBg    = Color(0xFFF0F2FF);
const Color kLightCard  = Color(0xFFFFFFFF);
const Color kLightCard2 = Color(0xFFF5F4FF);

// Text
const Color kTextPrimDark   = Color(0xFFECEEFF);
const Color kTextSecDark    = Color(0xFF8892AA);
const Color kTextPrimLight  = Color(0xFF0D0F1E);
const Color kTextSecLight   = Color(0xFF6B7280);

// Semantic
const Color kHealthGood     = Color(0xFF10B981); // green
const Color kHealthWarn     = Color(0xFFF59E0B); // amber  
const Color kHealthExceeded = Color(0xFFEF4444); // red
const Color kStockOk        = Color(0xFF06B6D4); // cyan
const Color kStockLow       = Color(0xFFF59E0B); // amber
const Color kStockCritical  = Color(0xFFEF4444); // red

// Gradients
const LinearGradient kVioletGradient = LinearGradient(
  colors: [Color(0xFF7C3AED), Color(0xFF06B6D4)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const LinearGradient kAmberGradient = LinearGradient(
  colors: [Color(0xFFF59E0B), Color(0xFFEF4444)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const LinearGradient kGreenGradient = LinearGradient(
  colors: [Color(0xFF10B981), Color(0xFF06B6D4)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

// Per-material accent colors (8 slots, cycles)
const List<Color> kMaterialAccents = [
  Color(0xFF7C3AED),
  Color(0xFF06B6D4),
  Color(0xFFF59E0B),
  Color(0xFF10B981),
  Color(0xFFEC4899),
  Color(0xFF3B82F6),
  Color(0xFF8B5CF6),
  Color(0xFF14B8A6),
];

Color materialAccent(int i) => kMaterialAccents[i % kMaterialAccents.length];
