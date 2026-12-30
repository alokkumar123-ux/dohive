import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class DohiveTheme {
  // Primary Palette - Dohive Deep Teal & Fresh Mint
  static const Color primaryTeal = Color(0xFF0C5A52);
  static const Color primaryTealDark = Color(0xFF08413B);
  static const Color primaryTealLight = Color(0xFF147D72);
  
  // Mint & Sage Accents
  static const Color mintBackground = Color(0xFFDCF2EC);
  static const Color mintSoft = Color(0xFFEAF7F4);
  static const Color mintBorder = Color(0xFFC7EAE1);

  // Vibrant Coral Accent (Buttons, Highlights, Call-to-Actions)
  static const Color coral = Color(0xFFFF5A36);
  static const Color coralLight = Color(0xFFFF7A5C);
  static const Color coralSoft = Color(0xFFFFF0EC);

  // Apple Neutral Colors
  static const Color background = Color(0xFFF8FAFC);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color borderSubtle = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFEDF2F7);

  // Text Colors
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textMuted = Color.fromARGB(255, 81, 87, 95);

  // Status Colors
  static const Color successGreen = Color(0xFF10B981);
  static const Color successGreenSoft = Color(0xFFE6F8F2);
  static const Color starGold = Color(0xFFF59E0B);
  static const Color infoBlue = Color(0xFF3B82F6);

  // Box Shadows (Apple Soft Elevation)
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: Colors.black.withOpacity(0.04),
      blurRadius: 16,
      offset: const Offset(0, 4),
      spreadRadius: 0,
    ),
    BoxShadow(
      color: Colors.black.withOpacity(0.02),
      blurRadius: 4,
      offset: const Offset(0, 1),
      spreadRadius: 0,
    ),
  ];

  static List<BoxShadow> get coralButtonShadow => [
    BoxShadow(
      color: coral.withOpacity(0.35),
      blurRadius: 18,
      offset: const Offset(0, 6),
      spreadRadius: 0,
    ),
  ];

  static List<BoxShadow> get navBarShadow => [
    BoxShadow(
      color: Colors.black.withOpacity(0.06),
      blurRadius: 20,
      offset: const Offset(0, -4),
      spreadRadius: 0,
    ),
  ];

  // Typography
  static TextStyle get logoStyle => GoogleFonts.plusJakartaSans(
    fontSize: 26,
    fontWeight: FontWeight.w800,
    color: primaryTeal,
    letterSpacing: -0.5,
  );

  static TextStyle get headingLarge => GoogleFonts.plusJakartaSans(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: textPrimary,
    letterSpacing: -0.4,
  );

  static TextStyle get headingMedium => GoogleFonts.plusJakartaSans(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: textPrimary,
    letterSpacing: -0.3,
  );

  static TextStyle get headingSmall => GoogleFonts.plusJakartaSans(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: textPrimary,
    letterSpacing: -0.2,
  );

  static TextStyle get bodyRegular => GoogleFonts.plusJakartaSans(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: textSecondary,
    height: 1.45,
  );

  static TextStyle get bodyMedium => GoogleFonts.plusJakartaSans(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: textPrimary,
  );

  static TextStyle get caption => GoogleFonts.plusJakartaSans(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: textSecondary,
  );

  static TextStyle get tagStyle => GoogleFonts.plusJakartaSans(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: const Color(0xFF475569),
  );
}
