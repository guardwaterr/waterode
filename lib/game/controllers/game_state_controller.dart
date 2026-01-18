import 'package:flame/components.dart';
import 'package:flutter/foundation.dart';

import '../components/hazards/hazards.dart';
import '../water_guard_game.dart';
import 'difficulty_controller.dart';
import 'hazard_spawner.dart';
import 'level_config.dart';

/// Callback types for game state events.
typedef GameOverCallback = void Function(int finalScore);
typedef SectorCompleteCallback = void Function(
  Sector sector,
  int score,
  int hazardsFixed,
  int ecoRating,
  double reservoirRemaining,
);
typedef LevelCompleteCallback = void Function(
  Level level,
  int score,
  int hazardsFixed,
  int ecoRating,
  double reservoirRemaining,
);
typedef ScoreCallback = void Function(int points, Vector2 position, bool isQuickFix);
typedef ReservoirCallback = void Function(double level, bool isDamage);

/// Manages the game state including tank level, score, and level progress.
/// 
/// ## Core Gameplay Loop
/// 
/// The tank starts full (100%). Active hazards (leaks, cracks, open valves)
/// drain the tank at their specific rates. The player must fix hazards to
/// reduce the drain rate and prevent the tank from emptying before time runs out.
/// 
/// **Drain Rates by Hazard Type:**
/// - Leak: 0.8% per second (small hole)
/// - Crack: 1.2% per second (larger opening)
/// - Valve: 2.0% per second (wide open)
/// 
/// **Win Condition:** Survive until time runs out with tank > 0%
/// **Lose Condition:** Tank reaches 0%
/// 
/// Fixing hazards awards points and stops their drain contribution.
/// Quick fixes (within 2 seconds) award bonus points.
class GameStateController extends Component with HasGameReference<WaterGuardGame> {
  /// Starting tank level (100%)
  static const double maxTankLevel = 100.0;
  
  /// Instant penalty when hazard exits screen unfixed.
  /// Represents permanent water loss from a missed leak.
  static const double missedHazardPenalty = 5.0;
  
  /// Low tank threshold for warning (30%)
  static const double lowTankThreshold = 30.0;
  
  /// Eco-Rating thresholds (based on remaining tank level)
  static const double threeStarThreshold = 70.0; // 70%+ = 3 stars
  static const double twoStarThreshold = 40.0;   // 40-69% = 2 stars
  // Below 40% = 1 star (if > 0%)
  
  /// Quick fix bonus multiplier (50% extra points)
  static const double quickFixBonus = 1.5;

  /// References
  late DifficultyController _difficultyController;
  late HazardSpawner _hazardSpawner;

  /// State variables
  double _tankLevel = maxTankLevel;
  int _score = 0;
  int _hazardsFixed = 0;
  double _timeRemaining = 0.0;
  bool _isGameOver = false;
  bool _isLevelComplete = false;
  Level? _currentLevel;

  /// Callbacks
  GameOverCallback? onGameOver;
  SectorCompleteCallback? onSectorComplete;
  ScoreCallback? onScoreAwarded;
  ReservoirCallback? onTankLevelChanged;
  VoidCallback? onLowTank;

  /// Getters for state
  double get tankLevel => _tankLevel;
  double get tankPercentage => _tankLevel / maxTankLevel;
  int get score => _score;
  int get hazardsFixed => _hazardsFixed;
  double get timeRemaining => _timeRemaining;
  bool get isGameOver => _isGameOver;
  bool get isLevelComplete => _isLevelComplete;
  bool get isLowTank => _tankLevel <= lowTankThreshold;
  
  /// Current total drain rate from all active hazards (% per second)
  double get currentDrainRate => _hazardSpawner.totalDrainRate;
  
  /// Number of active (unfixed) hazards on screen
  int get activeHazardCount => _hazardSpawner.activeHazards.length;
  
  // Legacy aliases for compatibility
  double get reservoirLevel => _tankLevel;
  double get reservoirPercentage => tankPercentage;
  double get sectorTimeRemaining => _timeRemaining;
  bool get isSectorComplete => _isLevelComplete;
  bool get isLowHealth => isLowTank;
  
  /// Gets the current sector from difficulty controller.
  Sector get currentSector => _difficultyController.currentSector;
  
  /// Gets the current level being played.
  Level? get currentLevel => _currentLevel;
  
  /// Gets the current game mode from difficulty controller.
  GameMode get gameMode => _difficultyController.gameMode;
  
  /// Whether the game is currently active (not paused, not game over, not level complete, and a level is loaded).
  bool get isGameActive => 
      _currentLevel != null && !_difficultyController.isPaused && !_isGameOver && !_isLevelComplete;

  /// Calculates the eco-rating (1-3 stars) based on tank level.
  int get ecoRating {
    if (_tankLevel >= threeStarThreshold) return 3;
    if (_tankLevel >= twoStarThreshold) return 2;
    return 1;
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    _difficultyController = game.difficultyController;
    _hazardSpawner = game.hazardSpawner;
    
    // Set up hazard callbacks
    _hazardSpawner.onHazardFixed = _onHazardFixed;
    _hazardSpawner.onHazardExitedUnfixed = _onHazardExitedUnfixed;
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    if (!isGameActive) return;
    
    // Update tank drain based on active hazards (type-specific rates)
    _updateTankDrain(dt);
    
    // Update level timer (only in story mode)
    if (_difficultyController.gameMode == GameMode.story) {
      _updateLevelTimer(dt);
    }
  }

  /// Updates tank drain based on active hazards.
  /// 
  /// Each hazard type has its own drain rate:
  /// - Leak: 0.8% per second
  /// - Crack: 1.2% per second  
  /// - Valve: 2.0% per second
  /// 
  /// Total drain = sum of all active hazard drain rates.
  void _updateTankDrain(double dt) {
    final totalDrainRate = _hazardSpawner.totalDrainRate;
    
    if (totalDrainRate <= 0) return;
    
    // Drain the tank based on combined hazard drain rates
    final drainAmount = totalDrainRate * dt;
    _applyDrain(drainAmount);
  }

  /// Updates the level timer and checks for completion.
  void _updateLevelTimer(double dt) {
    if (_timeRemaining <= 0) return;
    
    _timeRemaining -= dt;
    
    if (_timeRemaining <= 0) {
      _timeRemaining = 0;
      _completeLevel();
    }
  }

  /// Applies drain to the tank.
  void _applyDrain(double amount) {
    final oldLevel = _tankLevel;
    _tankLevel = (_tankLevel - amount).clamp(0.0, maxTankLevel);
    
    // Notify of change
    onTankLevelChanged?.call(_tankLevel, true);
    
    // Check for low tank warning
    if (oldLevel > lowTankThreshold && _tankLevel <= lowTankThreshold) {
      onLowTank?.call();
    }
    
    // Check for game over
    if (_tankLevel <= 0) {
      _triggerGameOver();
    }
  }

  /// Called when a hazard is fixed.
  /// 
  /// Fixing a hazard:
  /// 1. Stops its drain contribution immediately
  /// 2. Awards points (with quick fix bonus if applicable)
  /// 3. Increments the fixed hazard counter
  void _onHazardFixed(Hazard hazard) {
    if (_isGameOver || _isLevelComplete) return;
    
    _hazardsFixed++;
    
    // Calculate points (with quick fix bonus)
    int points = hazard.type.points;
    if (hazard.wasQuickFix) {
      points = (points * quickFixBonus).round();
    }
    
    _score += points;
    
    // Notify with position for visual feedback
    onScoreAwarded?.call(points, hazard.position.clone(), hazard.wasQuickFix);
  }

  /// Called when a hazard exits the screen unfixed.
  /// 
  /// A missed hazard causes instant water loss - the damage that
  /// "already happened" while it was on screen and not fixed.
  void _onHazardExitedUnfixed(Hazard hazard) {
    if (_isGameOver || _isLevelComplete) return;
    
    // Apply penalty - missed hazard means lost water
    _applyDrain(missedHazardPenalty);
  }

  /// Triggers game over state (tank empty).
  void _triggerGameOver() {
    if (_isGameOver) return;
    
    _isGameOver = true;
    _difficultyController.pause();
    
    onGameOver?.call(_score);
    game.showOverlay(WaterGuardGame.gameOverOverlay);
  }

  /// Completes the current level (survived until time ran out).
  void _completeLevel() {
    if (_isLevelComplete || _isGameOver) return;
    
    _isLevelComplete = true;
    _difficultyController.pause();
    
    onSectorComplete?.call(
      currentSector,
      _score,
      _hazardsFixed,
      ecoRating,
      _tankLevel,
    );
    
    game.showOverlay(WaterGuardGame.sectorCompleteOverlay);
  }

  /// Starts a new game session for the given sector (legacy).
  void startSector(Sector sector) {
    final level = LevelConfig.getFirstLevelOfSector(sector.number);
    startLevel(level);
  }

  /// Starts a new game session for the given level.
  /// Tank starts at 100%, player must survive until time runs out.
  void startLevel(Level level) {
    _currentLevel = level;
    _tankLevel = maxTankLevel;
    _score = 0;
    _hazardsFixed = 0;
    _timeRemaining = level.durationSeconds;
    _isGameOver = false;
    _isLevelComplete = false;
    
    onTankLevelChanged?.call(_tankLevel, false);
  }

  /// Starts endless mode (legacy).
  void startEndless() {
    startLevel(LevelConfig.endless);
  }

  /// Continues to the next level.
  /// Each level starts fresh with a full tank (100%).
  void continueToNextLevel(Level nextLevel) {
    _currentLevel = nextLevel;
    _tankLevel = maxTankLevel;
    _score = 0;
    _hazardsFixed = 0;
    _timeRemaining = nextLevel.durationSeconds;
    _isGameOver = false;
    _isLevelComplete = false;
    
    onTankLevelChanged?.call(_tankLevel, false);
  }

  /// Continues to the next sector (legacy).
  void continueToNextSector() {
    final nextSector = _getNextSector(currentSector);
    if (nextSector != null) {
      // Keep score and tank, but reset other state
      _hazardsFixed = 0;
      _timeRemaining = nextSector.durationSeconds;
      _isGameOver = false;
      _isLevelComplete = false;
    }
  }

  /// Gets the next sector, or null if all sectors complete.
  Sector? _getNextSector(Sector current) {
    switch (current) {
      case Sector.suburbs:
        return Sector.downtown;
      case Sector.downtown:
        return Sector.industrial;
      case Sector.industrial:
        return null; // All sectors complete
    }
  }

  /// Resets all game state.
  void reset() {
    _tankLevel = maxTankLevel;
    _score = 0;
    _hazardsFixed = 0;
    _timeRemaining = 0;
    _isGameOver = false;
    _isLevelComplete = false;
    _currentLevel = null;
  }

  /// Formats time remaining as MM:SS.
  String get formattedTimeRemaining {
    final minutes = (_timeRemaining / 60).floor();
    final seconds = (_timeRemaining % 60).floor();
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}

