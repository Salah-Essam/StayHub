import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Brand & Surfaces
  static const Color navyDark = Color(0xFF0D2238);
  static const Color navyHero = Color(0xFF102841);
  static const Color navyPrimary = Color(0xFF112A46);
  static const Color textPrimary = Color(0xFF152538);
  static const Color textSlate = Color(0xFF26394C);
  static const Color textSecondary = Color(0xFF6E7A86);
  static const Color textMuted = Color(0xFF8A939C);

  static const Color terracotta = Color(0xFFC9694B);
  static const Color terracottaHover = Color(0xFFB9593E);
  static const Color terracottaLight = Color(0xFFE8A085);
  static const Color terracottaEyebrow = Color(0xFFE7AD98);
  static const Color blushBg = Color(0xFFF7DDD4);

  static const Color creamBg = Color(0xFFF8F7F3);
  static const Color beigeSurface = Color(0xFFEFECE5);
  static const Color warmCardBg = Color(0xFFFBFAF7);
  static const Color borderLight = Color(0xFFE2DED5);
  static const Color borderInput = Color(0xFFD9D5CC);

  // AI Gradient
  static const Color purpleAiStart = Color(0xFF5B4BC4);
  static const Color purpleAiEnd = Color(0xFF8B5DD1);
  static const Color purpleSoftBg = Color(0xFFEEAFB);

  // Status Colors
  static const Color successGreen = Color(0xFF197443);
  static const Color successMint = Color(0xFF4DB47C);
  static const Color successBg = Color(0xFFE7F5EC);

  static const Color warningAmber = Color(0xFF946000);
  static const Color warningBg = Color(0xFFFFF4D6);

  static const Color dangerRed = Color(0xFFB93838);
  static const Color dangerBg = Color(0xFFFDEAEA);

  static const LinearGradient aiGradient = LinearGradient(
    colors: [purpleAiStart, purpleAiEnd],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}
