import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/game_panel.dart';
import '../../game/water_guard_game.dart';

/// Pause Menu overlay ("Break Time").
/// 
/// From the Implementation Plan (5.5 Pause Menu):
/// - Triggered by pause button during gameplay
/// - Freezes game loop and lowers audio volume
/// - Three buttons:
///   - "Resume Work" — unpauses game
///   - "Restart Sector" — resets current sector
///   - "Clock Out" — returns to Main Menu
class PauseOverlay extends StatefulWidget {
  final WaterGuardGame game;

  const PauseOverlay({
    super.key,
    required this.game,
  });

  @override
  State<PauseOverlay> createState() => _PauseOverlayState();
}

class _PauseOverlayState extends State<PauseOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutBack,
      ),
    );
    
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
    
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _resume() {
    _animationController.reverse().then((_) {
      widget.game.resumeGame();
    });
  }

  void _restart() {
    _animationController.reverse().then((_) {
      widget.game.restartSector();
    });
  }

  void _clockOut() {
    _animationController.reverse().then((_) {
      widget.game.stopGame();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.overlayBackground,
      child: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Center(
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isCompact = constraints.maxHeight < 450 || constraints.maxWidth < 400;
                  final padding = isCompact ? 20.0 : 32.0;
                  final iconSize = isCompact ? 48.0 : 64.0;
                  final iconInnerSize = isCompact ? 24.0 : 32.0;
                  
                  return ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: SingleChildScrollView(
                      child: AnimatedGamePanel(
                        padding: EdgeInsets.all(padding),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                          // Pause icon
                          Container(
                            width: iconSize,
                            height: iconSize,
                            decoration: BoxDecoration(
                              color: AppColors.hydroBlue.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.coffee,
                              color: AppColors.hydroBlue,
                              size: iconInnerSize,
                            ),
                          ),
                          SizedBox(height: isCompact ? 10 : 16),
                          
                          // Title
                          Text(
                            'BREAK TIME',
                            style: AppTextStyles.heading.copyWith(
                              color: AppColors.hydroBlue,
                              letterSpacing: 2,
                              fontSize: isCompact ? 20 : 28,
                            ),
                          ),
                          SizedBox(height: isCompact ? 4 : 8),
                          Text(
                            'Game Paused',
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.industrialSlate.withValues(alpha: 0.7),
                              fontSize: isCompact ? 12 : 14,
                            ),
                          ),
                          
                          SizedBox(height: isCompact ? 20 : 32),
                          
                          // Resume button (primary action)
                          SizedBox(
                            width: double.infinity,
                            child: GameButton(
                              text: 'Resume Work',
                              onPressed: _resume,
                              style: GameButtonStyle.primary,
                            ),
                          ),
                          SizedBox(height: isCompact ? 8 : 12),
                          
                          // Restart button
                          SizedBox(
                            width: double.infinity,
                            child: GameButton(
                              text: 'Restart Sector',
                              onPressed: _restart,
                              style: GameButtonStyle.secondary,
                            ),
                          ),
                          SizedBox(height: isCompact ? 8 : 12),
                          
                          // Clock out button (destructive)
                          SizedBox(
                            width: double.infinity,
                            child: GameButton(
                              text: 'Clock Out',
                              onPressed: _clockOut,
                              style: GameButtonStyle.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

