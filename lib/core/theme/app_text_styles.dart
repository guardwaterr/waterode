import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Centralized text styles based on the Design Language System.
/// Font: Baloo 2 (bundled in assets/fonts/)
abstract class AppTextStyles {
  static const String _fontFamily = 'Baloo2';
  
  // Game Logo / Main Title - ExtraBold (800), ALL CAPS
  static const TextStyle logo = TextStyle(
    fontFamily: _fontFamily,
    fontWeight: FontWeight.w800,
    fontSize: 48,
    color: AppColors.pureWhite,
    letterSpacing: 2,
  );
  
  // Screen Headings - Bold (700), Title Case
  static const TextStyle heading = TextStyle(
    fontFamily: _fontFamily,
    fontWeight: FontWeight.w700,
    fontSize: 32,
    color: AppColors.industrialSlate,
  );
  
  // Button Text - SemiBold (600), ALL CAPS
  static const TextStyle button = TextStyle(
    fontFamily: _fontFamily,
    fontWeight: FontWeight.w600,
    fontSize: 20,
    color: AppColors.pureWhite,
    letterSpacing: 1,
  );
  
  // Body Text / Tutorials - Medium (500), Sentence case
  static const TextStyle body = TextStyle(
    fontFamily: _fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 16,
    color: AppColors.industrialSlate,
  );
  
  // Numbers / Stats - Bold (700), Center-aligned
  static const TextStyle stats = TextStyle(
    fontFamily: _fontFamily,
    fontWeight: FontWeight.w700,
    fontSize: 24,
    color: AppColors.industrialSlate,
  );
  
  // HUD elements - smaller stats for in-game display
  static const TextStyle hud = TextStyle(
    fontFamily: _fontFamily,
    fontWeight: FontWeight.w700,
    fontSize: 18,
    color: AppColors.pureWhite,
  );
  
  // Score popup - floating text during gameplay
  static const TextStyle scorePopup = TextStyle(
    fontFamily: _fontFamily,
    fontWeight: FontWeight.w700,
    fontSize: 28,
    color: AppColors.safetyGreen,
  );
  
  // Subtitle / Secondary text
  static const TextStyle subtitle = TextStyle(
    fontFamily: _fontFamily,
    fontWeight: FontWeight.w500,
    fontSize: 14,
    color: AppColors.disabledGrey,
  );
}

