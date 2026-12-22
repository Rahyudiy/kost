import 'package:flutter/material.dart';

/// Palet warna resmi aplikasi kost (Emerald-Mint, Coin Gold & Minimal Surfaces).
class AppColors {
  AppColors._();

  // Emerald Gradient Canvas (Diturunkan dari warna dompet logo)
  static const Color emeraldDarkest = Color(0xFF0D3B31);
  static const Color emeraldPrimary = Color(0xFF1B6654);
  static const Color emeraldVibrant = Color(0xFF2E8B75);
  static const Color mintGlow = Color(0xFF5CC4A8);
  static const Color mintSoft = Color(0xFFD6F3EA);

  // Warm Gold Accent (Diturunkan dari koin rumah & bintang logo)
  static const Color coinGold = Color(0xFFF7C352);
  static const Color coinGoldSoft = Color(0xFFFFF4D6);

  // Clean Minimalist Surfaces
  static const Color canvasLight = Color(0xFFF7F9F8);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color pillSurface = Color(0xFFEEF3F1);
  static const Color hairlineBorder = Color(0xFFE0EAE6);

  // Typography & Semantic Colors
  static const Color textPrimary = Color(0xFF102620);
  static const Color textSecondary = Color(0xFF617871);
  static const Color statusSafe = Color(0xFF247A65);
  static const Color statusWarning = Color(0xFFE09422);
  static const Color statusDanger = Color(0xFFD64545);

  // Hero Emerald Linear Gradient
  static const LinearGradient emeraldHeroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [emeraldDarkest, emeraldPrimary, emeraldVibrant],
    stops: [0.0, 0.55, 1.0],
  );
}
