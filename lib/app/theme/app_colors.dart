import 'package:flutter/material.dart';

/// Colour palette taken from the PlanMates HTML design.
class AppColors {
  AppColors._();

  static const background = Color(0xFF080808);
  static const surface = Color(0xFF151515);
  static const surface2 = Color(0xFF202020);
  static const surfaceFlat = Color(0xFF121212);
  static const field = Color(0xFF151515);
  static const accent = Color(0xFF8B5CF6);
  static const accent2 = Color(0xFF22D3EE);
  static const accent3 = Color(0xFF4F46E5);
  static const accentSoft = Color(0xFFA78BFA);
  static const lavender = Color(0xFFC4B5FD);
  static const indigoSoft = Color(0xFFA5B4FC);
  static const text = Color(0xFFF7F7F7);
  static const muted = Color(0xFF858585);
  static const green = Color(0xFF63D6A1);
  static const yellow = Color(0xFFFFC857);
  static const danger = Color(0xFFF87171);

  // Borders and neutral fills
  static const border = Color(0xFF252525);
  static const borderStrong = Color(0xFF343434);
  static const borderPill = Color(0xFF414141);
  static const chipBg = Color(0xFF252525);
  static const divider = Color(0xFF2B2B2B);
  static const label = Color(0xFFAAAAAA);
  static const navBg = Color(0xFF171627);
  static const navBorder = Color(0xFF39305A);
  static const selectedBg = Color(0xFF211A3A);

  // Gradients
  static const buttonGradient = LinearGradient(
    colors: [accent, accent3],
    begin: Alignment(-1, -0.4),
    end: Alignment(1, 0.4),
  );
  static const progressGradient = LinearGradient(colors: [accent, accent2]);
  static const bannerGradient = LinearGradient(
    colors: [Color(0xFF241344), Color(0xFF111A35)],
    begin: Alignment(-1, -0.5),
    end: Alignment(1, 0.5),
  );
  static const avatarGradient = LinearGradient(
    colors: [accent, Color(0xFF3730A3)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
