import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_button.dart';
import '../../game/water_guard_game.dart';

/// Main Menu overlay ("City HQ").
///
/// From the Implementation Plan (5.2 Main Menu):
/// - Display game logo prominently
/// - Show "Top Efficiency" high score
/// - Vertical button stack: Start Shift, Manual, Privacy Protocol
/// - After Sector 3 completion, show additional "Endless Shift" button
/// - Toolbox icon in corner opens settings popup
class MainMenuOverlay extends StatefulWidget {
  final WaterGuardGame game;

  const MainMenuOverlay({super.key, required this.game});

  @override
  State<MainMenuOverlay> createState() => _MainMenuOverlayState();
}

class _MainMenuOverlayState extends State<MainMenuOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  int _highScore = 0;
  int _endlessHighScore = 0;
  bool _endlessUnlocked = false;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutBack,
          ),
        );

    _animationController.forward();

    // Load saved data - for now using placeholders
    // Phase 8 will implement actual persistence
    _loadSavedData();
  }

  void _loadSavedData() {
    // Placeholder - will be replaced in Phase 8
    setState(() {
      _highScore = 0;
      _endlessHighScore = 0;
      _endlessUnlocked = false;
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _startGame() {
    // Open level selection instead of starting directly
    widget.game.showOverlay(WaterGuardGame.levelSelectOverlay);
  }

  void _startEndlessMode() {
    widget.game.startEndlessMode();
  }

  void _openManual() {
    widget.game.showOverlay(WaterGuardGame.tutorialOverlay);
  }

  void _openPrivacy() {
    widget.game.showOverlay(WaterGuardGame.privacyOverlay);
  }

  void _openSettings() {
    widget.game.addOverlay(WaterGuardGame.settingsOverlay);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        // Gradient background reminiscent of city skyline at dusk
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF1A3A52), // Dark sky blue
            Color(0xFF2D5A7B), // Medium blue
            AppColors.hydroBlue, // Brand blue
          ],
          stops: [0.0, 0.5, 1.0],
        ),
      ),
      child: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Use vertical layout on narrow/short screens
                final isCompact = constraints.maxWidth < 700 || constraints.maxHeight < 500;
                final padding = isCompact 
                    ? const EdgeInsets.symmetric(horizontal: 24, vertical: 16)
                    : const EdgeInsets.symmetric(horizontal: 48, vertical: 24);

                if (isCompact) {
                  return Padding(
                    padding: padding,
                    child: _buildCompactLayout(constraints),
                  );
                }

                return Padding(
                  padding: padding,
                  child: Row(
                    children: [
                      // Left side - Logo and branding
                      Expanded(flex: 5, child: _buildLogoSection(compact: false)),

                      const SizedBox(width: 48),

                      // Right side - Menu buttons
                      Expanded(flex: 4, child: _buildMenuSection(compact: false)),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactLayout(BoxConstraints constraints) {
    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Toolbox button (top right)
          Align(alignment: Alignment.topRight, child: _buildToolboxButton()),
          
          const SizedBox(height: 8),
          
          // Logo section
          _buildLogoSection(compact: true),
          
          const SizedBox(height: 24),
          
          // Menu buttons
          _buildMenuSection(compact: true),
        ],
      ),
    );
  }

  Widget _buildLogoSection({required bool compact}) {
    final logoSize = compact ? 150.0 : 280.0;
    final spacing = compact ? 16.0 : 24.0;
    
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      children: [
        // Game logo
        Image.asset(
          'assets/images/logo.png',
          width: logoSize,
          height: logoSize,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => Column(
            children: [
              Icon(
                Icons.water_drop,
                size: compact ? 60 : 100,
                color: AppColors.pureWhite,
              ),
              const SizedBox(height: 8),
              Text(
                'WATER GUARD',
                style: AppTextStyles.logo.copyWith(fontSize: compact ? 24 : 36),
              ),
            ],
          ),
        ),
        SizedBox(height: spacing),
        // High score display
        _buildHighScoreDisplay(compact: compact),
      ],
    );
  }

  Widget _buildHighScoreDisplay({required bool compact}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 16 : 24, 
        vertical: compact ? 8 : 12,
      ),
      decoration: BoxDecoration(
        color: AppColors.industrialSlate.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(compact ? 12 : 16),
        border: Border.all(
          color: AppColors.hydroBlue.withValues(alpha: 0.5),
          width: 2,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.emoji_events,
                color: AppColors.actionOrange,
                size: compact ? 18 : 24,
              ),
              SizedBox(width: compact ? 6 : 8),
              Text(
                'TOP EFFICIENCY',
                style: AppTextStyles.hud.copyWith(
                  color: AppColors.actionOrange,
                  fontSize: compact ? 11 : 14,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 2 : 4),
          Text(
            _highScore.toString().padLeft(6, '0'),
            style: AppTextStyles.stats.copyWith(
              color: AppColors.pureWhite,
              fontSize: compact ? 22 : 32,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (_endlessUnlocked) ...[
            SizedBox(height: compact ? 4 : 8),
            Text(
              'Endless: ${_endlessHighScore.toString().padLeft(6, '0')}',
              style: AppTextStyles.subtitle.copyWith(
                color: AppColors.pureWhite.withValues(alpha: 0.7),
                fontSize: compact ? 11 : 14,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMenuSection({required bool compact}) {
    final buttonSpacing = compact ? 12.0 : 16.0;
    
    if (compact) {
      // Compact layout: centered buttons without spacers
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Menu buttons
          GameButton(
            text: 'Start Shift',
            onPressed: _startGame,
            style: GameButtonStyle.primary,
          ),
          SizedBox(height: buttonSpacing),

          if (_endlessUnlocked) ...[
            GameButton(
              text: 'Endless Shift',
              onPressed: _startEndlessMode,
              style: GameButtonStyle.secondary,
            ),
            SizedBox(height: buttonSpacing),
          ],

          GameButton(
            text: 'Manual',
            onPressed: _openManual,
            style: GameButtonStyle.secondary,
          ),
          SizedBox(height: buttonSpacing),

          GameButton(
            text: 'Privacy Protocol',
            onPressed: _openPrivacy,
            style: GameButtonStyle.secondary,
          ),
        ],
      );
    }
    
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Toolbox button (top right)
        Align(alignment: Alignment.topRight, child: _buildToolboxButton()),

        const Spacer(),

        // Menu buttons
        GameButton(
          text: 'Start Shift',
          onPressed: _startGame,
          style: GameButtonStyle.primary,
        ),
        SizedBox(height: buttonSpacing),

        if (_endlessUnlocked) ...[
          GameButton(
            text: 'Endless Shift',
            onPressed: _startEndlessMode,
            style: GameButtonStyle.secondary,
          ),
          SizedBox(height: buttonSpacing),
        ],

        GameButton(
          text: 'Manual',
          onPressed: _openManual,
          style: GameButtonStyle.secondary,
        ),
        SizedBox(height: buttonSpacing),

        GameButton(
          text: 'Privacy Protocol',
          onPressed: _openPrivacy,
          style: GameButtonStyle.secondary,
        ),

        const Spacer(),
      ],
    );
  }

  Widget _buildToolboxButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _openSettings,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.industrialSlate.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.pureWhite.withValues(alpha: 0.3),
              width: 2,
            ),
          ),
          child: const Icon(Icons.build, color: AppColors.pureWhite, size: 28),
        ),
      ),
    );
  }
}
