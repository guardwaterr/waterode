import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_button.dart';
import '../../game/controllers/level_config.dart';
import '../../game/water_guard_game.dart';

/// Level Selection overlay ("Select Sector").
/// 
/// Displays all available levels organized by sector with:
/// - Unlock status (locked/unlocked)
/// - Best eco-rating (stars) for completed levels
/// - Visual indication of current recommended level
class LevelSelectOverlay extends StatefulWidget {
  final WaterGuardGame game;

  const LevelSelectOverlay({super.key, required this.game});

  @override
  State<LevelSelectOverlay> createState() => _LevelSelectOverlayState();
}

class _LevelSelectOverlayState extends State<LevelSelectOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // Track unlocked levels and best ratings
  String _maxUnlockedLevelId = '1-1';
  Map<String, int> _bestRatings = {};
  bool _endlessUnlocked = false;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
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

    // Load saved progress from SharedPreferences
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Load unlocked level (defaults to 1-1 if not set)
    final maxUnlocked = prefs.getString('maxUnlockedLevelId') ?? '1-1';
    final endlessUnlocked = prefs.getBool('endlessUnlocked') ?? false;
    
    // Load best ratings for each level
    final Map<String, int> ratings = {};
    for (final level in LevelConfig.storyLevels) {
      final rating = prefs.getInt('levelRating_${level.id}');
      if (rating != null) {
        ratings[level.id] = rating;
      }
    }
    
    if (mounted) {
      setState(() {
        _maxUnlockedLevelId = maxUnlocked;
        _endlessUnlocked = endlessUnlocked;
        _bestRatings = ratings;
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  bool _isLevelUnlocked(Level level) {
    if (level.isEndless) return _endlessUnlocked;
    
    final unlockedLevel = LevelConfig.getLevelById(_maxUnlockedLevelId);
    if (unlockedLevel == null) return level.id == '1-1';
    
    // Find indices in story levels
    final levelIndex = LevelConfig.storyLevels.indexWhere((l) => l.id == level.id);
    final unlockedIndex = LevelConfig.storyLevels.indexWhere((l) => l.id == _maxUnlockedLevelId);
    
    return levelIndex <= unlockedIndex;
  }

  void _selectLevel(Level level) {
    if (!_isLevelUnlocked(level)) return;
    
    _animationController.reverse().then((_) {
      widget.game.startGameWithLevel(level);
    });
  }

  void _goBack() {
    _animationController.reverse().then((_) {
      widget.game.showOverlay(WaterGuardGame.mainMenuOverlay);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF1A3A52),
            Color(0xFF2D5A7B),
            AppColors.hydroBlue,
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
                final isCompact = constraints.maxWidth < 700 || constraints.maxHeight < 450;
                final padding = isCompact ? 16.0 : 24.0;
                
                return Padding(
                  padding: EdgeInsets.all(padding),
                  child: Column(
                    children: [
                      // Header
                      _buildHeader(compact: isCompact),
                      
                      SizedBox(height: isCompact ? 16 : 24),
                      
                      // Level grid
                      Expanded(
                        child: _buildLevelGrid(compact: isCompact),
                      ),
                      
                      SizedBox(height: isCompact ? 12 : 16),
                      
                      // Back button
                      SizedBox(
                        width: isCompact ? 150 : 200,
                        child: GameButton(
                          text: 'Back',
                          onPressed: _goBack,
                          style: GameButtonStyle.secondary,
                        ),
                      ),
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

  Widget _buildHeader({required bool compact}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.map,
          color: AppColors.pureWhite,
          size: compact ? 24 : 32,
        ),
        SizedBox(width: compact ? 8 : 12),
        Text(
          'SELECT SECTOR',
          style: AppTextStyles.heading.copyWith(
            color: AppColors.pureWhite,
            letterSpacing: 2,
            fontSize: compact ? 18 : 28,
          ),
        ),
      ],
    );
  }

  Widget _buildLevelGrid({required bool compact}) {
    final spacing = compact ? 8.0 : 16.0;
    
    return SingleChildScrollView(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sector 1
              _buildSectorColumn(1, 'The Suburbs', compact: compact),
              SizedBox(width: spacing),
              // Sector 2
              _buildSectorColumn(2, 'Downtown', compact: compact),
              SizedBox(width: spacing),
              // Sector 3
              _buildSectorColumn(3, 'Industrial Zone', compact: compact),
              SizedBox(width: spacing),
              // Endless
              _buildEndlessColumn(compact: compact),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectorColumn(int sectorNumber, String sectorName, {required bool compact}) {
    final levels = LevelConfig.getLevelsForSector(sectorNumber);
    final columnWidth = compact ? 100.0 : 140.0;
    
    return SizedBox(
      width: columnWidth,
      child: Column(
        children: [
          // Sector header
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 16, 
              vertical: compact ? 6 : 8,
            ),
            decoration: BoxDecoration(
              color: AppColors.industrialSlate.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(compact ? 8 : 12),
            ),
            child: Column(
              children: [
                Text(
                  'SECTOR $sectorNumber',
                  style: AppTextStyles.hud.copyWith(
                    color: AppColors.hydroBlue,
                    fontSize: compact ? 11 : 14,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  sectorName,
                  style: AppTextStyles.subtitle.copyWith(
                    color: AppColors.pureWhite.withValues(alpha: 0.8),
                    fontSize: compact ? 9 : 12,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          
          SizedBox(height: compact ? 8 : 12),
          
          // Level cards
          ...levels.map((level) => Padding(
            padding: EdgeInsets.only(bottom: compact ? 6 : 8),
            child: _buildLevelCard(level, compact: compact),
          )),
        ],
      ),
    );
  }

  Widget _buildEndlessColumn({required bool compact}) {
    final columnWidth = compact ? 100.0 : 140.0;
    
    return SizedBox(
      width: columnWidth,
      child: Column(
        children: [
          // Endless header
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 16, 
              vertical: compact ? 6 : 8,
            ),
            decoration: BoxDecoration(
              color: AppColors.industrialSlate.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(compact ? 8 : 12),
            ),
            child: Column(
              children: [
                Text(
                  'ENDLESS',
                  style: AppTextStyles.hud.copyWith(
                    color: AppColors.actionOrange,
                    fontSize: compact ? 11 : 14,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  'Survival Mode',
                  style: AppTextStyles.subtitle.copyWith(
                    color: AppColors.pureWhite.withValues(alpha: 0.8),
                    fontSize: compact ? 9 : 12,
                  ),
                ),
              ],
            ),
          ),
          
          SizedBox(height: compact ? 8 : 12),
          
          // Endless card
          _buildLevelCard(LevelConfig.endless, compact: compact),
        ],
      ),
    );
  }

  Widget _buildLevelCard(Level level, {required bool compact}) {
    final isUnlocked = _isLevelUnlocked(level);
    final bestRating = _bestRatings[level.id] ?? 0;
    final isNextLevel = level.id == _maxUnlockedLevelId || 
                        (level.id == '1-1' && _maxUnlockedLevelId == '1-1');
    
    final cardPadding = compact ? 8.0 : 12.0;
    final idFontSize = compact ? 18.0 : 24.0;
    final durationFontSize = compact ? 9.0 : 11.0;
    final lockIconSize = compact ? 18.0 : 24.0;
    final buttonPaddingH = compact ? 8.0 : 12.0;
    final buttonPaddingV = compact ? 3.0 : 4.0;
    final buttonFontSize = compact ? 8.0 : 10.0;
    final spacing = compact ? 4.0 : 8.0;
    final smallSpacing = compact ? 2.0 : 4.0;
    
    return GestureDetector(
      onTap: isUnlocked ? () => _selectLevel(level) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.all(cardPadding),
        decoration: BoxDecoration(
          color: isUnlocked 
              ? AppColors.pipelineGrey.withValues(alpha: 0.95)
              : AppColors.industrialSlate.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(compact ? 12 : 16),
          border: Border.all(
            color: isNextLevel 
                ? AppColors.safetyGreen
                : isUnlocked 
                    ? AppColors.hydroBlue
                    : AppColors.disabledGrey,
            width: isNextLevel ? 3 : 2,
          ),
          boxShadow: isUnlocked
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    offset: Offset(compact ? 2 : 4, compact ? 2 : 4),
                    blurRadius: 0,
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Level ID
            Text(
              level.isEndless ? '∞' : level.displayId,
              style: AppTextStyles.stats.copyWith(
                color: isUnlocked 
                    ? AppColors.industrialSlate
                    : AppColors.disabledGrey,
                fontSize: idFontSize,
              ),
            ),
            
            SizedBox(height: smallSpacing),
            
            // Duration or Endless indicator
            Text(
              level.isEndless 
                  ? 'Survive!'
                  : '${level.durationSeconds.toInt()}s',
              style: AppTextStyles.subtitle.copyWith(
                color: isUnlocked 
                    ? AppColors.industrialSlate.withValues(alpha: 0.7)
                    : AppColors.disabledGrey,
                fontSize: durationFontSize,
              ),
            ),
            
            SizedBox(height: spacing),
            
            // Stars or Lock
            if (isUnlocked)
              _buildStars(bestRating, compact: compact)
            else
              Icon(
                Icons.lock,
                color: AppColors.disabledGrey,
                size: lockIconSize,
              ),
            
            SizedBox(height: spacing),
            
            // Play indicator for unlocked levels
            if (isUnlocked)
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: buttonPaddingH, 
                  vertical: buttonPaddingV,
                ),
                decoration: BoxDecoration(
                  color: isNextLevel 
                      ? AppColors.safetyGreen
                      : AppColors.hydroBlue,
                  borderRadius: BorderRadius.circular(compact ? 6 : 8),
                ),
                child: Text(
                  isNextLevel ? 'PLAY' : 'REPLAY',
                  style: AppTextStyles.button.copyWith(
                    fontSize: buttonFontSize,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStars(int rating, {required bool compact}) {
    final starSize = compact ? 14.0 : 18.0;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        final isFilled = index < rating;
        return Icon(
          isFilled ? Icons.star : Icons.star_border,
          color: isFilled ? AppColors.actionOrange : AppColors.disabledGrey,
          size: starSize,
        );
      }),
    );
  }
}
