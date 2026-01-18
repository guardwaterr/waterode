import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../game/controllers/difficulty_controller.dart';
import '../../game/controllers/level_config.dart';
import '../../game/water_guard_game.dart';

/// HUD overlay displayed during gameplay.
/// 
/// From the Implementation Plan (4.5 HUD Implementation):
/// - Sector label (top left)
/// - Reservoir level bar (top center) — animate smoothly, flash red when low
/// - Score display (top right) — animate counting up
/// - Pause button (top corner)
class HudOverlay extends StatefulWidget {
  final WaterGuardGame game;

  const HudOverlay({
    super.key,
    required this.game,
  });

  @override
  State<HudOverlay> createState() => _HudOverlayState();
}

class _HudOverlayState extends State<HudOverlay> with SingleTickerProviderStateMixin {
  /// Animation controller for low health flash
  late AnimationController _flashController;
  late Animation<Color?> _flashAnimation;
  
  /// Timer for periodic updates
  Timer? _updateTimer;
  
  /// Displayed score (for counting animation)
  int _displayedScore = 0;
  int _targetScore = 0;
  
  /// Cached values for display
  double _tankLevel = 100.0;
  double _drainRate = 0.0;
  int _activeHazards = 0;
  double _timeRemaining = 0.0;
  Sector _currentSector = Sector.suburbs;
  Level? _currentLevel;
  GameMode _gameMode = GameMode.story;
  bool _isLowTank = false;

  @override
  void initState() {
    super.initState();
    
    // Flash animation for low health
    _flashController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    
    _flashAnimation = ColorTween(
      begin: AppColors.hydroBlue,
      end: AppColors.alertRed,
    ).animate(CurvedAnimation(
      parent: _flashController,
      curve: Curves.easeInOut,
    ));
    
    // NOTE: We intentionally DO NOT set up callbacks here.
    // The game's callbacks (in water_guard_game.dart _setupCallbacks) handle
    // visual effects (floating score, sparkles) and audio (alarm sounds).
    // The HUD uses periodic polling via _updateState() instead, which avoids
    // overwriting those important game callbacks.
    
    // Periodic update timer - polls game state directly
    _updateTimer = Timer.periodic(
      const Duration(milliseconds: 50),
      (_) => _updateState(),
    );
  }

  void _updateState() {
    if (!mounted) return;
    
    final gameState = widget.game.gameStateController;
    final difficulty = widget.game.difficultyController;
    
    setState(() {
      _tankLevel = gameState.tankLevel;
      _drainRate = gameState.currentDrainRate;
      _activeHazards = gameState.activeHazardCount;
      _timeRemaining = gameState.timeRemaining;
      _currentSector = difficulty.currentSector;
      _currentLevel = difficulty.currentLevel;
      _gameMode = difficulty.gameMode;
      _targetScore = gameState.score;
      _isLowTank = gameState.isLowTank;
      
      // Smooth score counting
      if (_displayedScore < _targetScore) {
        final diff = _targetScore - _displayedScore;
        _displayedScore += (diff * 0.3).ceil().clamp(1, diff);
      }
    });
    
    // Update flash animation state
    if (_isLowTank && !_flashController.isAnimating) {
      _flashController.repeat(reverse: true);
    } else if (!_isLowTank && _flashController.isAnimating) {
      _flashController.stop();
      _flashController.reset();
    }
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    _flashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Use IgnorePointer on the entire HUD except for interactive elements
    // This allows touch events to pass through to the game canvas below
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 600 || constraints.maxHeight < 400;
          final padding = isCompact 
              ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
              : const EdgeInsets.symmetric(horizontal: 24, vertical: 16);
          
          return Padding(
            padding: padding,
            child: Column(
              children: [
                // Top HUD row - IgnorePointer so touches pass through to game
                IgnorePointer(
                  child: isCompact 
                      ? _buildCompactHudRow()
                      : _buildHudRow(),
                ),
                
                // Timer (below reservoir bar, only in story mode)
                if (_gameMode == GameMode.story)
                  IgnorePointer(
                    child: Padding(
                      padding: EdgeInsets.only(top: isCompact ? 4 : 8),
                      child: _buildTimeDisplay(compact: isCompact),
                    ),
                  ),
                
                const Spacer(),
                
                // Pause button (bottom right) - NOT wrapped in IgnorePointer
                // so it remains interactive
                Align(
                  alignment: Alignment.bottomRight,
                  child: _buildPauseButton(compact: isCompact),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHudRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Sector label (top left)
        _buildSectorLabel(compact: false),
        
        const Spacer(),
        
        // Water tank bar (top center)
        Expanded(
          flex: 3,
          child: _buildTankBar(compact: false),
        ),
        
        const Spacer(),
        
        // Score display (top right)
        _buildScoreDisplay(compact: false),
      ],
    );
  }

  Widget _buildCompactHudRow() {
    return Column(
      children: [
        // Top row: Sector and Score
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildSectorLabel(compact: true),
            _buildScoreDisplay(compact: true),
          ],
        ),
        const SizedBox(height: 8),
        // Tank bar below
        _buildTankBar(compact: true),
      ],
    );
  }

  /// Builds the sector/level label display.
  Widget _buildSectorLabel({required bool compact}) {
    String sectorText;
    String sectorName;
    
    if (_currentLevel != null) {
      sectorText = _currentLevel!.isEndless
          ? 'ENDLESS'
          : 'LEVEL ${_currentLevel!.displayId}';
      sectorName = _currentLevel!.name;
    } else {
      sectorText = _gameMode == GameMode.endless
          ? 'ENDLESS'
          : 'SECTOR ${_currentSector.number}';
      sectorName = _gameMode == GameMode.endless
          ? 'Endless Shift'
          : _getSectorName(_currentSector);
    }
    
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 16, 
        vertical: compact ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: AppColors.industrialSlate.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(compact ? 8 : 12),
        border: Border.all(
          color: AppColors.hydroBlue,
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            sectorText,
            style: AppTextStyles.hud.copyWith(
              color: AppColors.hydroBlue,
              fontSize: compact ? 11 : 14,
            ),
          ),
          Text(
            sectorName,
            style: AppTextStyles.hud.copyWith(
              fontSize: compact ? 9 : 12,
              color: AppColors.pureWhite.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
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

  /// Builds the water tank bar with drain rate indicator.
  Widget _buildTankBar({required bool compact}) {
    return AnimatedBuilder(
      animation: _flashController,
      builder: (context, child) {
        final barColor = _isLowTank 
            ? _flashAnimation.value ?? AppColors.hydroBlue
            : AppColors.hydroBlue;
        
        return Container(
          padding: EdgeInsets.all(compact ? 3 : 4),
          decoration: BoxDecoration(
            color: AppColors.industrialSlate.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(compact ? 12 : 16),
            border: Border.all(
              color: _isLowTank ? AppColors.alertRed : AppColors.industrialSlate,
              width: compact ? 2 : 3,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Label with drain rate
              Padding(
                padding: EdgeInsets.only(bottom: compact ? 2 : 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.water_drop,
                      color: barColor,
                      size: compact ? 14 : 18,
                    ),
                    SizedBox(width: compact ? 3 : 4),
                    Text(
                      compact ? 'TANK' : 'WATER TANK',
                      style: AppTextStyles.hud.copyWith(
                        fontSize: compact ? 10 : 12,
                        letterSpacing: 1,
                      ),
                    ),
                    // Drain rate indicator
                    if (_drainRate > 0) ...[
                      SizedBox(width: compact ? 4 : 8),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 4 : 6, 
                          vertical: compact ? 1 : 2,
                        ),
                        decoration: BoxDecoration(
                          color: _getDrainColor().withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(compact ? 4 : 6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.arrow_downward,
                              color: _getDrainColor(),
                              size: compact ? 10 : 12,
                            ),
                            Text(
                              '${_drainRate.toStringAsFixed(1)}%/s',
                              style: AppTextStyles.hud.copyWith(
                                fontSize: compact ? 8 : 10,
                                color: _getDrainColor(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // Bar
              Container(
                height: compact ? 18 : 24,
                decoration: BoxDecoration(
                  color: AppColors.industrialSlate,
                  borderRadius: BorderRadius.circular(compact ? 9 : 12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(compact ? 9 : 12),
                  child: Stack(
                    children: [
                      // Background
                      Container(
                        color: AppColors.industrialSlate.withValues(alpha: 0.5),
                      ),
                      // Fill
                      AnimatedFractionallySizedBox(
                        duration: const Duration(milliseconds: 200),
                        widthFactor: (_tankLevel / 100).clamp(0.0, 1.0),
                        alignment: Alignment.centerLeft,
                        child: Container(
                          decoration: BoxDecoration(
                            color: barColor,
                            borderRadius: BorderRadius.circular(compact ? 9 : 12),
                          ),
                        ),
                      ),
                      // Percentage text with active hazard count
                      Center(
                        child: Text(
                          compact 
                              ? '${_tankLevel.round()}%'
                              : '${_tankLevel.round()}%${_activeHazards > 0 ? ' • $_activeHazards leaks' : ''}',
                          style: AppTextStyles.hud.copyWith(
                            fontSize: compact ? 11 : 14,
                            shadows: [
                              const Shadow(
                                color: AppColors.industrialSlate,
                                offset: Offset(1, 1),
                                blurRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Returns color based on drain rate severity
  Color _getDrainColor() {
    if (_drainRate >= 4.0) return AppColors.alertRed;     // Critical
    if (_drainRate >= 2.0) return AppColors.actionOrange; // Warning
    return AppColors.pureWhite;                            // Normal
  }

  /// Builds the score display.
  Widget _buildScoreDisplay({required bool compact}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 16, 
        vertical: compact ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: AppColors.industrialSlate.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(compact ? 8 : 12),
        border: Border.all(
          color: AppColors.safetyGreen,
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            compact ? 'SAVED' : 'GALLONS SAVED',
            style: AppTextStyles.hud.copyWith(
              color: AppColors.safetyGreen,
              fontSize: compact ? 9 : 12,
              letterSpacing: 1,
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 100),
            child: Text(
              _displayedScore.toString().padLeft(6, '0'),
              key: ValueKey(_displayedScore),
              style: AppTextStyles.stats.copyWith(
                color: AppColors.pureWhite,
                fontSize: compact ? 16 : 24,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the time remaining display.
  Widget _buildTimeDisplay({required bool compact}) {
    final minutes = (_timeRemaining / 60).floor();
    final seconds = (_timeRemaining % 60).floor();
    final timeText = '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    
    final isLowTime = _timeRemaining <= 30 && _timeRemaining > 0;
    
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12, 
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: AppColors.industrialSlate.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(compact ? 6 : 8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.timer,
            color: isLowTime ? AppColors.actionOrange : AppColors.pureWhite,
            size: compact ? 14 : 16,
          ),
          SizedBox(width: compact ? 3 : 4),
          Text(
            timeText,
            style: AppTextStyles.hud.copyWith(
              fontSize: compact ? 13 : 16,
              color: isLowTime ? AppColors.actionOrange : AppColors.pureWhite,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the pause button.
  Widget _buildPauseButton({required bool compact}) {
    final buttonSize = compact ? 44.0 : 56.0;
    final iconSize = compact ? 24.0 : 32.0;
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => widget.game.pauseGame(),
        borderRadius: BorderRadius.circular(compact ? 12 : 16),
        child: Container(
          width: buttonSize,
          height: buttonSize,
          decoration: BoxDecoration(
            color: AppColors.industrialSlate.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(compact ? 12 : 16),
            border: Border.all(
              color: AppColors.pureWhite.withValues(alpha: 0.5),
              width: 2,
            ),
          ),
          child: Icon(
            Icons.pause,
            color: AppColors.pureWhite,
            size: iconSize,
          ),
        ),
      ),
    );
  }
}

/// Animated version of FractionallySizedBox for smooth transitions.
class AnimatedFractionallySizedBox extends ImplicitlyAnimatedWidget {
  final double? widthFactor;
  final double? heightFactor;
  final AlignmentGeometry alignment;
  final Widget? child;

  const AnimatedFractionallySizedBox({
    super.key,
    this.widthFactor,
    this.heightFactor,
    this.alignment = Alignment.center,
    this.child,
    required super.duration,
    super.curve = Curves.linear,
  });

  @override
  ImplicitlyAnimatedWidgetState<AnimatedFractionallySizedBox> createState() =>
      _AnimatedFractionallySizedBoxState();
}

class _AnimatedFractionallySizedBoxState
    extends ImplicitlyAnimatedWidgetState<AnimatedFractionallySizedBox> {
  Tween<double>? _widthFactor;
  Tween<double>? _heightFactor;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _widthFactor = visitor(
      _widthFactor,
      widget.widthFactor ?? 1.0,
      (value) => Tween<double>(begin: value as double),
    ) as Tween<double>?;
    
    _heightFactor = visitor(
      _heightFactor,
      widget.heightFactor ?? 1.0,
      (value) => Tween<double>(begin: value as double),
    ) as Tween<double>?;
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: _widthFactor?.evaluate(animation),
      heightFactor: _heightFactor?.evaluate(animation),
      alignment: widget.alignment,
      child: widget.child,
    );
  }
}

