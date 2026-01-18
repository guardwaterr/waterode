import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/game_panel.dart';
import '../../game/controllers/difficulty_controller.dart';
import '../../game/controllers/level_config.dart';
import '../../game/water_guard_game.dart';

/// Sector Complete overlay ("Sector Secured").
/// 
/// From the Implementation Plan (5.6 Sector Complete Screen):
/// - Displayed when sector timer reaches zero with health above 0%
/// - Shows stats: Hazards Fixed, Gallons Saved, Eco-Rating (1-3 stars)
/// - Two buttons:
///   - "Next Sector" — loads next sector
///   - "Clock Out" — returns to Main Menu
class SectorCompleteOverlay extends StatefulWidget {
  final WaterGuardGame game;

  const SectorCompleteOverlay({
    super.key,
    required this.game,
  });

  @override
  State<SectorCompleteOverlay> createState() => _SectorCompleteOverlayState();
}

class _SectorCompleteOverlayState extends State<SectorCompleteOverlay>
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
    
    // Save progress when level is completed
    _saveProgress();
  }

  /// Saves the completed level progress to SharedPreferences.
  Future<void> _saveProgress() async {
    final currentLevel = widget.game.currentLevel;
    if (currentLevel == null || currentLevel.isEndless) return;
    
    final prefs = await SharedPreferences.getInstance();
    final gameState = widget.game.gameStateController;
    
    // Save the eco-rating for this level (only if better than previous)
    final previousRating = prefs.getInt('levelRating_${currentLevel.id}') ?? 0;
    if (gameState.ecoRating > previousRating) {
      await prefs.setInt('levelRating_${currentLevel.id}', gameState.ecoRating);
    }
    
    // Determine the next level to unlock
    final nextLevel = LevelConfig.getNextLevel(currentLevel);
    
    if (nextLevel != null) {
      // Get current max unlocked level
      final currentMaxUnlocked = prefs.getString('maxUnlockedLevelId') ?? '1-1';
      final currentMaxIndex = LevelConfig.storyLevels.indexWhere((l) => l.id == currentMaxUnlocked);
      final nextLevelIndex = LevelConfig.storyLevels.indexWhere((l) => l.id == nextLevel.id);
      
      // Only update if we're unlocking a new level
      if (nextLevelIndex > currentMaxIndex) {
        await prefs.setString('maxUnlockedLevelId', nextLevel.id);
      }
    } else {
      // All story levels complete - unlock endless mode
      await prefs.setBool('endlessUnlocked', true);
      
      // Ensure the last level is marked as the max unlocked
      await prefs.setString('maxUnlockedLevelId', currentLevel.id);
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _nextSector() {
    _animationController.reverse().then((_) {
      widget.game.continueToNextSector();
    });
  }

  void _clockOut() {
    _animationController.reverse().then((_) {
      widget.game.stopGame();
    });
  }

  bool get _hasNextLevel {
    final currentLevel = widget.game.currentLevel;
    if (currentLevel == null || currentLevel.isEndless) return false;
    return LevelConfig.getNextLevel(currentLevel) != null;
  }

  String _getLevelName() {
    final currentLevel = widget.game.currentLevel;
    if (currentLevel != null) {
      return currentLevel.isEndless ? 'Endless Shift' : currentLevel.name;
    }
    return _getSectorName(widget.game.difficultyController.currentSector);
  }

  String _getLevelDisplayId() {
    final currentLevel = widget.game.currentLevel;
    if (currentLevel != null) {
      return currentLevel.displayId;
    }
    return 'Sector ${widget.game.difficultyController.currentSector.number}';
  }

  String _getNextLevelName() {
    final currentLevel = widget.game.currentLevel;
    if (currentLevel == null) return '';
    final nextLevel = LevelConfig.getNextLevel(currentLevel);
    if (nextLevel == null) return '';
    return '${nextLevel.displayId}: ${nextLevel.name}';
  }

  String _getSectorName(Sector sector) {
    switch (sector) {
      case Sector.suburbs:
        return 'The Suburbs';
      case Sector.downtown:
        return 'Downtown';
      case Sector.industrial:
        return 'Industrial Zone';
    }
  }

  @override
  Widget build(BuildContext context) {
    final gameState = widget.game.gameStateController;
    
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
                  final isCompact = constraints.maxHeight < 550 || constraints.maxWidth < 450;
                  final padding = isCompact ? 20.0 : 32.0;
                  final iconSize = isCompact ? 52.0 : 72.0;
                  final iconInnerSize = isCompact ? 28.0 : 40.0;
                  
                  return ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 500),
                    child: SingleChildScrollView(
                      child: AnimatedGamePanel(
                        padding: EdgeInsets.all(padding),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Success icon
                            Container(
                              width: iconSize,
                              height: iconSize,
                              decoration: BoxDecoration(
                                color: AppColors.safetyGreen.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.check_circle,
                                color: AppColors.safetyGreen,
                                size: iconInnerSize,
                              ),
                            ),
                            SizedBox(height: isCompact ? 10 : 16),
                            
                            // Title
                            Text(
                              'LEVEL COMPLETE!',
                              style: AppTextStyles.heading.copyWith(
                                color: AppColors.safetyGreen,
                                letterSpacing: 2,
                                fontSize: isCompact ? 20 : 28,
                              ),
                            ),
                            Text(
                              '${_getLevelDisplayId()} - ${_getLevelName()}',
                              style: AppTextStyles.body.copyWith(
                                color: AppColors.industrialSlate.withValues(alpha: 0.7),
                                fontSize: isCompact ? 12 : 14,
                              ),
                            ),
                            
                            SizedBox(height: isCompact ? 16 : 24),
                            
                            // Eco-Rating stars
                            _buildEcoRating(gameState.ecoRating, compact: isCompact),
                            
                            SizedBox(height: isCompact ? 16 : 24),
                            
                            // Stats
                            _buildStatsRow(compact: isCompact),
                            
                            SizedBox(height: isCompact ? 20 : 32),
                            
                            // Buttons
                            if (_hasNextLevel) ...[
                              SizedBox(
                                width: double.infinity,
                                child: GameButton(
                                  text: 'Next: ${_getNextLevelName()}',
                                  onPressed: _nextSector,
                                  style: GameButtonStyle.primary,
                                ),
                              ),
                              SizedBox(height: isCompact ? 8 : 12),
                            ] else ...[
                              // All levels complete message
                              Container(
                                padding: EdgeInsets.all(isCompact ? 12 : 16),
                                decoration: BoxDecoration(
                                  color: AppColors.safetyGreen.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.safetyGreen.withValues(alpha: 0.3),
                                    width: 2,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.emoji_events,
                                      color: AppColors.actionOrange,
                                      size: isCompact ? 24 : 32,
                                    ),
                                    SizedBox(height: isCompact ? 6 : 8),
                                    Text(
                                      'All Levels Complete!',
                                      style: AppTextStyles.button.copyWith(
                                        color: AppColors.safetyGreen,
                                        fontSize: isCompact ? 13 : 16,
                                      ),
                                    ),
                                    SizedBox(height: isCompact ? 2 : 4),
                                    Text(
                                      'Endless Shift is now unlocked!',
                                      style: AppTextStyles.body.copyWith(
                                        color: AppColors.industrialSlate,
                                        fontSize: isCompact ? 11 : 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: isCompact ? 12 : 16),
                            ],
                            
                            SizedBox(
                              width: double.infinity,
                              child: GameButton(
                                text: 'Clock Out',
                                onPressed: _clockOut,
                                style: _hasNextLevel 
                                    ? GameButtonStyle.secondary 
                                    : GameButtonStyle.primary,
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

  Widget _buildEcoRating(int rating, {bool compact = false}) {
    final starSize = compact ? 28.0 : 40.0;
    return Column(
      children: [
        Text(
          'ECO-RATING',
          style: AppTextStyles.hud.copyWith(
            color: AppColors.actionOrange,
            fontSize: compact ? 10 : 12,
            letterSpacing: 1,
          ),
        ),
        SizedBox(height: compact ? 6 : 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (index) {
            final isFilled = index < rating;
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 2 : 4),
              child: Image.asset(
                isFilled
                    ? 'assets/images/icon_star_filled.png'
                    : 'assets/images/icon_star_outline.png',
                width: starSize,
                height: starSize,
                errorBuilder: (context, error, stackTrace) => Icon(
                  isFilled ? Icons.star : Icons.star_border,
                  color: AppColors.actionOrange,
                  size: starSize,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildStatsRow({bool compact = false}) {
    final gameState = widget.game.gameStateController;
    final spacing = compact ? 8.0 : 16.0;
    
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Hazards Fixed',
            gameState.hazardsFixed.toString(),
            Icons.build,
            compact: compact,
          ),
        ),
        SizedBox(width: spacing),
        Expanded(
          child: _buildStatCard(
            'Gallons Saved',
            gameState.score.toString(),
            Icons.water_drop,
            compact: compact,
          ),
        ),
        SizedBox(width: spacing),
        Expanded(
          child: _buildStatCard(
            'Reservoir',
            '${gameState.reservoirLevel.round()}%',
            Icons.local_gas_station,
            compact: compact,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, {bool compact = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: compact ? 10 : 16, 
        horizontal: compact ? 8 : 12,
      ),
      decoration: BoxDecoration(
        color: AppColors.industrialSlate.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(compact ? 10 : 12),
        border: Border.all(
          color: AppColors.industrialSlate.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: AppColors.hydroBlue,
            size: compact ? 18 : 24,
          ),
          SizedBox(height: compact ? 4 : 8),
          Text(
            value,
            style: AppTextStyles.stats.copyWith(
              color: AppColors.industrialSlate,
              fontSize: compact ? 16 : 20,
            ),
          ),
          SizedBox(height: compact ? 2 : 4),
          Text(
            label,
            style: AppTextStyles.subtitle.copyWith(
              fontSize: compact ? 9 : 11,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

