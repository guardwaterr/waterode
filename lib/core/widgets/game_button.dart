import 'package:flutter/material.dart';

import '../../game/controllers/audio_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Button style variants based on Design Language
enum GameButtonStyle {
  /// Safety Green - for primary actions (Start, Resume, Next)
  primary,
  /// Action Orange - for secondary actions
  secondary,
  /// Alert Red - for destructive actions (Quit, Clock Out)
  danger,
}

/// A reusable button component following the "3D Pop" style from Design Language.
/// 
/// Visual Properties:
/// - Shape: Rounded rectangles with 16dp corner radius
/// - Border: 3dp solid border in Industrial Slate color
/// - Shadow: 4dp solid bottom shadow (creates 3D depth)
/// - Text: White with subtle text shadow
/// 
/// Interaction States:
/// - Idle: Full shadow visible, button at normal position
/// - Pressed: Shadow reduces to 0dp, button visually moves down 4dp
/// - Disabled: Grey fill, no shadow, reduced opacity
/// 
/// Audio (Phase 6):
/// - Plays button press sound effect when tapped
class GameButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final GameButtonStyle style;
  final double? width;
  final bool enabled;
  /// Whether to play sound on tap (default true)
  final bool playSound;

  const GameButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.style = GameButtonStyle.primary,
    this.width,
    this.enabled = true,
    this.playSound = true,
  });

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _shadowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    
    _shadowAnimation = Tween<double>(begin: 4.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color get _buttonColor {
    if (!widget.enabled) return AppColors.disabledGrey;
    
    switch (widget.style) {
      case GameButtonStyle.primary:
        return AppColors.safetyGreen;
      case GameButtonStyle.secondary:
        return AppColors.actionOrange;
      case GameButtonStyle.danger:
        return AppColors.alertRed;
    }
  }

  Color get _shadowColor {
    if (!widget.enabled) return AppColors.disabledGrey;
    
    switch (widget.style) {
      case GameButtonStyle.primary:
        return AppColors.safetyGreenDark;
      case GameButtonStyle.secondary:
        return AppColors.actionOrangeDark;
      case GameButtonStyle.danger:
        return AppColors.alertRedDark;
    }
  }

  void _handleTapDown(TapDownDetails details) {
    if (!widget.enabled) return;
    _controller.forward();
  }

  void _handleTapUp(TapUpDetails details) {
    if (!widget.enabled) return;
    
    // Play button sound (Phase 6)
    if (widget.playSound) {
      AudioService().playButtonSound();
    }
    
    _controller.reverse().then((_) {
      widget.onPressed?.call();
    });
  }

  void _handleTapCancel() {
    if (!widget.enabled) return;
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Transform.translate(
              offset: Offset(0, 4 - _shadowAnimation.value),
              child: Container(
                width: widget.width,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: _buttonColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.industrialSlate,
                    width: 3,
                  ),
                  boxShadow: widget.enabled
                      ? [
                          BoxShadow(
                            color: _shadowColor,
                            offset: Offset(0, _shadowAnimation.value),
                            blurRadius: 0,
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    widget.text.toUpperCase(),
                    style: AppTextStyles.button.copyWith(
                      color: AppColors.pureWhite,
                      shadows: [
                        Shadow(
                          color: AppColors.industrialSlate.withValues(alpha: 0.5),
                          offset: const Offset(1, 1),
                          blurRadius: 2,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
