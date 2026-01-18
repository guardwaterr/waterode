import 'package:flutter/material.dart';

/// Centralized color definitions based on the Design Language System.
/// Theme: "Eco-Industrial Pop"
abstract class AppColors {
  // Primary Colors (Brand and Environment)
  
  /// Main brand color, water elements, headers
  static const Color hydroBlue = Color(0xFF2D9CDB);
  
  /// Pipe color, panel backgrounds
  static const Color pipelineGrey = Color(0xFFF2F4F6);
  
  /// Outlines, text, shadows, dark backgrounds
  static const Color industrialSlate = Color(0xFF2C3E50);
  
  // Functional Colors (Game Mechanics)
  
  /// Hazards, primary action buttons, warnings
  static const Color actionOrange = Color(0xFFF2994A);
  
  /// Success states, "fixed" feedback, start buttons
  static const Color safetyGreen = Color(0xFF27AE60);
  
  /// Critical health, quit buttons, damage indicators
  static const Color alertRed = Color(0xFFEB5757);
  
  // Neutral Colors
  
  /// Text on dark buttons, icon fills
  static const Color pureWhite = Color(0xFFFFFFFF);
  
  /// Locked content, inactive buttons
  static const Color disabledGrey = Color(0xFFBDBDBD);
  
  // Derived Colors (for shadows and effects)
  
  /// Darker shade of hydroBlue for shadows
  static const Color hydroBlueDark = Color(0xFF1A7BB8);
  
  /// Darker shade of safetyGreen for shadows
  static const Color safetyGreenDark = Color(0xFF1E8449);
  
  /// Darker shade of alertRed for shadows
  static const Color alertRedDark = Color(0xFFC0392B);
  
  /// Darker shade of actionOrange for shadows
  static const Color actionOrangeDark = Color(0xFFD68910);
  
  /// Semi-transparent overlay for popups (50% black)
  static const Color overlayBackground = Color(0x80000000);
}

