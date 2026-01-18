import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// A floating text component that displays score popups when hazards are fixed.
/// 
/// From the Implementation Plan (4.3 Scoring Logic):
/// - Display floating score text at the fix location
/// - Text floats upward while fading out
class FloatingScoreText extends TextComponent with HasPaint {
  /// Duration of the float animation
  static const double animationDuration = 1.0;
  
  /// Distance to float upward
  static const double floatDistance = 80.0;
  
  /// The base text color for opacity calculations
  final Color _baseColor;
  
  /// Track current opacity for manual fade
  double _currentOpacity = 1.0;

  FloatingScoreText({
    required int points,
    required Vector2 position,
    bool isQuickFix = false,
  }) : _baseColor = isQuickFix ? AppColors.actionOrange : AppColors.safetyGreen,
       super(
    text: '+$points',
    position: position,
    anchor: Anchor.center,
    textRenderer: TextPaint(
      style: TextStyle(
        fontFamily: 'Baloo2',
        fontWeight: FontWeight.w700,
        fontSize: isQuickFix ? 32 : 28,
        color: isQuickFix ? AppColors.actionOrange : AppColors.safetyGreen,
        shadows: const [
          Shadow(
            color: AppColors.industrialSlate,
            offset: Offset(2, 2),
            blurRadius: 2,
          ),
        ],
      ),
    ),
  );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // Add upward movement effect
    add(
      MoveByEffect(
        Vector2(0, -floatDistance),
        EffectController(
          duration: animationDuration,
          curve: Curves.easeOut,
        ),
      ),
    );
    
    // Remove after animation completes
    // Note: We handle opacity fade manually in update() since TextComponent
    // doesn't support OpacityEffect directly
    add(
      RemoveEffect(
        delay: animationDuration,
      ),
    );
    
    // Add slight scale effect for impact
    scale = Vector2.all(0.5);
    add(
      ScaleEffect.to(
        Vector2.all(1.0),
        EffectController(
          duration: 0.2,
          curve: Curves.easeOutBack,
        ),
      ),
    );
  }

  /// Track elapsed time for fade animation
  double _elapsedTime = 0.0;

  @override
  void update(double dt) {
    super.update(dt);
    
    // Manual opacity fade since TextComponent doesn't support OpacityEffect
    _elapsedTime += dt;
    final progress = (_elapsedTime / animationDuration).clamp(0.0, 1.0);
    
    // Ease-in curve for fade
    _currentOpacity = 1.0 - (progress * progress);
    
    // Update text color with new opacity
    textRenderer = TextPaint(
      style: TextStyle(
        fontFamily: 'Baloo2',
        fontWeight: FontWeight.w700,
        fontSize: (textRenderer as TextPaint).style.fontSize,
        color: _baseColor.withValues(alpha: _currentOpacity),
        shadows: [
          Shadow(
            color: AppColors.industrialSlate.withValues(alpha: _currentOpacity),
            offset: const Offset(2, 2),
            blurRadius: 2,
          ),
        ],
      ),
    );
  }
}

