import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/game_panel.dart';
import '../../game/water_guard_game.dart';

/// Game Over overlay ("System Failure").
/// 
/// From the Implementation Plan (5.7 Game Over Screen):
/// - Displayed when reservoir reaches 0%
/// - Shows final score
/// - Shows random educational tip about water conservation
/// - Two buttons:
///   - "Retry Sector" — restarts current sector
///   - "Clock Out" — returns to Main Menu
class GameOverOverlay extends StatefulWidget {
  final WaterGuardGame game;

  const GameOverOverlay({
    super.key,
    required this.game,
  });

  @override
  State<GameOverOverlay> createState() => _GameOverOverlayState();
}

class _GameOverOverlayState extends State<GameOverOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _shakeAnimation;
  
  late String _educationalTip;
  
  /// Educational tips about water conservation from GDD
  static const List<String> _tips = [
    "Did you know? A leaking toilet can waste 200 gallons a day!",
    "Fixing leaks saves money and the planet.",
    "The average home loses 10,000 gallons yearly to leaks.",
    "A dripping faucet can waste over 3,000 gallons per year.",
    "Checking pipes monthly can prevent major water loss.",
    "Water-efficient fixtures save up to 30% on bills.",
    "Small leaks can waste over 1 trillion gallons annually in the US.",
    "Insulating pipes prevents freezing and bursting.",
  ];

  @override
  void initState() {
    super.initState();
    
    // Select random tip
    _educationalTip = _tips[Random().nextInt(_tips.length)];
    
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(begin: 1.2, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.elasticOut,
      ),
    );
    
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
    
    // Shake animation for impact
    _shakeAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 10.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 10.0, end: -10.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -10.0, end: 5.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 5.0, end: -5.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -5.0, end: 0.0), weight: 1),
    ]).animate(CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
    ));
    
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _retry() {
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
    final gameState = widget.game.gameStateController;
    
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Container(
          // Red tint overlay as per GDD
          color: AppColors.alertRed.withValues(
            alpha: 0.3 * (1 - _animationController.value).clamp(0.0, 1.0) + 0.5,
          ),
          child: SafeArea(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Center(
                child: Transform.translate(
                  offset: Offset(_shakeAnimation.value, 0),
                  child: ScaleTransition(
                    scale: _scaleAnimation,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxHeight < 500 || constraints.maxWidth < 400;
                        final padding = isCompact ? 20.0 : 32.0;
                        final iconSize = isCompact ? 52.0 : 72.0;
                        final iconInnerSize = isCompact ? 28.0 : 40.0;
                        
                        return ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 450),
                          child: SingleChildScrollView(
                            child: GamePanel(
                              padding: EdgeInsets.all(padding),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Failure icon
                                  Container(
                                    width: iconSize,
                                    height: iconSize,
                                    decoration: BoxDecoration(
                                      color: AppColors.alertRed.withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.warning_amber_rounded,
                                      color: AppColors.alertRed,
                                      size: iconInnerSize,
                                    ),
                                  ),
                                  SizedBox(height: isCompact ? 10 : 16),
                                  
                                  // Title
                                  Text(
                                    'RESERVOIR DRY!',
                                    style: AppTextStyles.heading.copyWith(
                                      color: AppColors.alertRed,
                                      letterSpacing: 2,
                                      fontSize: isCompact ? 20 : 28,
                                    ),
                                  ),
                                  SizedBox(height: isCompact ? 2 : 4),
                                  Text(
                                    'System Failure',
                                    style: AppTextStyles.body.copyWith(
                                      color: AppColors.industrialSlate.withValues(alpha: 0.7),
                                      fontSize: isCompact ? 12 : 14,
                                    ),
                                  ),
                                  
                                  SizedBox(height: isCompact ? 16 : 24),
                                  
                                  // Final score
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: isCompact ? 20 : 32,
                                      vertical: isCompact ? 10 : 16,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.industrialSlate.withValues(alpha: 0.05),
                                      borderRadius: BorderRadius.circular(isCompact ? 12 : 16),
                                      border: Border.all(
                                        color: AppColors.industrialSlate.withValues(alpha: 0.1),
                                        width: 2,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          'GALLONS SAVED',
                                          style: AppTextStyles.hud.copyWith(
                                            color: AppColors.hydroBlue,
                                            fontSize: isCompact ? 10 : 12,
                                            letterSpacing: 1,
                                          ),
                                        ),
                                        SizedBox(height: isCompact ? 2 : 4),
                                        Text(
                                          gameState.score.toString().padLeft(6, '0'),
                                          style: AppTextStyles.stats.copyWith(
                                            color: AppColors.industrialSlate,
                                            fontSize: isCompact ? 26 : 36,
                                            fontFeatures: const [FontFeature.tabularFigures()],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  
                                  SizedBox(height: isCompact ? 14 : 20),
                                  
                                  // Educational tip
                                  Container(
                                    padding: EdgeInsets.all(isCompact ? 10 : 16),
                                    decoration: BoxDecoration(
                                      color: AppColors.hydroBlue.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(isCompact ? 10 : 12),
                                    ),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          Icons.lightbulb_outline,
                                          color: AppColors.hydroBlue,
                                          size: isCompact ? 16 : 20,
                                        ),
                                        SizedBox(width: isCompact ? 8 : 12),
                                        Expanded(
                                          child: Text(
                                            _educationalTip,
                                            style: AppTextStyles.body.copyWith(
                                              color: AppColors.industrialSlate,
                                              fontSize: isCompact ? 11 : 14,
                                              fontStyle: FontStyle.italic,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  
                                  SizedBox(height: isCompact ? 18 : 28),
                                  
                                  // Buttons
                                  SizedBox(
                                    width: double.infinity,
                                    child: GameButton(
                                      text: 'Retry Sector',
                                      onPressed: _retry,
                                      style: GameButtonStyle.primary,
                                    ),
                                  ),
                                  SizedBox(height: isCompact ? 8 : 12),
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
          ),
        );
      },
    );
  }
}

