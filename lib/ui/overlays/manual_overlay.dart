import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/game_panel.dart';
import '../../game/water_guard_game.dart';

/// Manual overlay (How to Play screen).
/// 
/// From the Implementation Plan (5.3 Manual Screen):
/// - Simple tutorial showing the three gestures with visual examples
/// - Tap gesture over leak image
/// - Swipe gesture over crack image
/// - Hold gesture over valve image
/// - "Got it!" button returns to Main Menu
class ManualOverlay extends StatefulWidget {
  final WaterGuardGame game;

  const ManualOverlay({
    super.key,
    required this.game,
  });

  @override
  State<ManualOverlay> createState() => _ManualOverlayState();
}

class _ManualOverlayState extends State<ManualOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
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

  void _goBack() {
    _animationController.reverse().then((_) {
      widget.game.showOverlay(WaterGuardGame.mainMenuOverlay);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.overlayBackground,
      child: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Responsive breakpoints
                  final isCompact = constraints.maxHeight < 500 || constraints.maxWidth < 600;
                  final padding = isCompact ? 16.0 : 32.0;
                  
                  return ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    child: AnimatedGamePanel(
                      padding: EdgeInsets.all(padding),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Title
                          Text(
                            'MANUAL',
                            style: AppTextStyles.heading.copyWith(
                              color: AppColors.hydroBlue,
                              letterSpacing: 2,
                              fontSize: isCompact ? 20 : 28,
                            ),
                          ),
                          SizedBox(height: isCompact ? 4 : 8),
                          Text(
                            'Learn how to fix hazards',
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.industrialSlate.withValues(alpha: 0.8),
                              fontSize: isCompact ? 12 : 14,
                            ),
                          ),
                          SizedBox(height: isCompact ? 12 : 24),
                          
                          // Gesture tutorials - scrollable and responsive
                          Expanded(
                            child: SingleChildScrollView(
                              child: isCompact
                                  ? _buildCompactGestureRow()
                                  : _buildGestureRow(),
                            ),
                          ),
                          
                          SizedBox(height: isCompact ? 8 : 16),
                          
                          // Footer text
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isCompact ? 12 : 24,
                              vertical: isCompact ? 8 : 12,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.hydroBlue.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              "Save water. Save the City. Don't let the Reservoir hit 0%!",
                              style: AppTextStyles.body.copyWith(
                                color: AppColors.industrialSlate,
                                fontStyle: FontStyle.italic,
                                fontSize: isCompact ? 11 : 14,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          
                          SizedBox(height: isCompact ? 12 : 24),
                          
                          // Got it button
                          SizedBox(
                            width: isCompact ? 150 : 200,
                            child: GameButton(
                              text: "Got it!",
                              onPressed: _goBack,
                              style: GameButtonStyle.primary,
                            ),
                          ),
                        ],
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

  Widget _buildGestureRow() {
    return Row(
      children: [
        Expanded(child: _buildGestureCard(
          'TAP',
          'to patch leaks',
          Icons.touch_app,
          'hazard_leak_1.png',
          AppColors.hydroBlue,
          compact: false,
        )),
        const SizedBox(width: 16),
        Expanded(child: _buildGestureCard(
          'SWIPE',
          'to weld cracks',
          Icons.swipe,
          'hazard_crack.png',
          AppColors.actionOrange,
          compact: false,
        )),
        const SizedBox(width: 16),
        Expanded(child: _buildGestureCard(
          'HOLD',
          'to tighten valves',
          Icons.back_hand,
          'hazard_valve.png',
          AppColors.safetyGreen,
          compact: false,
        )),
      ],
    );
  }

  Widget _buildCompactGestureRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _buildGestureCard(
          'TAP',
          'to patch leaks',
          Icons.touch_app,
          'hazard_leak_1.png',
          AppColors.hydroBlue,
          compact: true,
        )),
        const SizedBox(width: 8),
        Expanded(child: _buildGestureCard(
          'SWIPE',
          'to weld cracks',
          Icons.swipe,
          'hazard_crack.png',
          AppColors.actionOrange,
          compact: true,
        )),
        const SizedBox(width: 8),
        Expanded(child: _buildGestureCard(
          'HOLD',
          'to tighten valves',
          Icons.back_hand,
          'hazard_valve.png',
          AppColors.safetyGreen,
          compact: true,
        )),
      ],
    );
  }

  Widget _buildGestureCard(
    String gesture,
    String description,
    IconData icon,
    String imagePath,
    Color accentColor, {
    required bool compact,
  }) {
    final imageSize = compact ? 50.0 : 80.0;
    final iconSize = compact ? 32.0 : 48.0;
    final iconInnerSize = compact ? 16.0 : 24.0;
    final padding = compact ? 10.0 : 16.0;
    final spacing = compact ? 6.0 : 16.0;
    final smallSpacing = compact ? 4.0 : 12.0;
    final gestureFontSize = compact ? 14.0 : 18.0;
    final descFontSize = compact ? 11.0 : 14.0;

    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(compact ? 12 : 16),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Hazard image
          Container(
            width: imageSize,
            height: imageSize,
            decoration: BoxDecoration(
              color: AppColors.pipelineGrey,
              borderRadius: BorderRadius.circular(compact ? 8 : 12),
              border: Border.all(
                color: AppColors.industrialSlate.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(compact ? 6 : 10),
              child: Image.asset(
                'assets/images/$imagePath',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.warning,
                  size: compact ? 24 : 40,
                  color: accentColor,
                ),
              ),
            ),
          ),
          SizedBox(height: spacing),
          
          // Gesture icon
          Container(
            width: iconSize,
            height: iconSize,
            decoration: BoxDecoration(
              color: accentColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.4),
                  blurRadius: compact ? 4 : 8,
                  offset: Offset(0, compact ? 2 : 4),
                ),
              ],
            ),
            child: Icon(
              icon,
              color: AppColors.pureWhite,
              size: iconInnerSize,
            ),
          ),
          SizedBox(height: smallSpacing),
          
          // Gesture text
          Text(
            gesture,
            style: AppTextStyles.button.copyWith(
              color: accentColor,
              fontSize: gestureFontSize,
            ),
          ),
          SizedBox(height: compact ? 2 : 4),
          Text(
            description,
            style: AppTextStyles.body.copyWith(
              color: AppColors.industrialSlate.withValues(alpha: 0.8),
              fontSize: descFontSize,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

