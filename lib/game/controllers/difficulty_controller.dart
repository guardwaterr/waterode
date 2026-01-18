import 'package:flame/components.dart';

import 'level_config.dart';

/// Game mode types
enum GameMode {
  /// Story mode with levels
  story,
  /// Endless mode unlocked after completing all levels
  endless,
}

/// Sector difficulty levels (legacy - kept for compatibility)
enum Sector {
  /// Sector 1: The Suburbs (Tutorial) - 60s, slow speed
  suburbs(1, 60, 1.0),
  /// Sector 2: Downtown (Intermediate) - 90s, 1.5x speed
  downtown(2, 90, 1.5),
  /// Sector 3: Industrial Zone (Hard) - 120s, 2x speed
  industrial(3, 120, 2.0);

  final int number;
  final double durationSeconds;
  final double speedMultiplier;

  const Sector(this.number, this.durationSeconds, this.speedMultiplier);
}

/// Manages scroll speed and difficulty based on the current sector.
/// 
/// Scroll speed rules from the Implementation Plan:
/// - Sector 1: Base speed
/// - Sector 2: 1.5x base speed
/// - Sector 3: 2x base speed
/// - Endless Mode: Starts at base speed, increases 10% every 30 seconds
class DifficultyController extends Component {
  /// Base scroll speed in pixels per second.
  /// This is the speed at Sector 1.
  static const double baseScrollSpeed = 150.0;
  
  /// Parallax speed multipliers for each layer.
  /// Layer 1 (Sky): Slowest - 0.2x pipe speed
  /// Layer 2 (City): Medium - 0.5x pipe speed
  /// Layer 3 (Foreground): Fastest - 0.8x pipe speed
  static const double skySpeedMultiplier = 0.2;
  static const double citySpeedMultiplier = 0.5;
  static const double foregroundSpeedMultiplier = 0.8;
  
  /// Endless mode speed increase interval (seconds)
  static const double endlessSpeedIncreaseInterval = 30.0;
  
  /// Endless mode speed increase percentage (10%)
  static const double endlessSpeedIncreasePercent = 0.10;

  GameMode _gameMode = GameMode.story;
  Sector _currentSector = Sector.suburbs;
  Level? _currentLevel;
  double _endlessModeTime = 0.0;
  double _endlessSpeedMultiplier = 1.0;
  bool _isPaused = false;

  /// Current game mode
  GameMode get gameMode => _gameMode;

  /// Current sector (only relevant in story mode, legacy)
  Sector get currentSector => _currentSector;
  
  /// Current level being played
  Level? get currentLevel => _currentLevel;

  /// Whether the game is currently paused
  bool get isPaused => _isPaused;

  /// Current scroll speed for the pipe in pixels per second.
  double get pipeScrollSpeed {
    if (_isPaused) return 0.0;
    
    // Use level's speed multiplier if available
    if (_currentLevel != null) {
      final levelMultiplier = _currentLevel!.isEndless
          ? _endlessSpeedMultiplier
          : _currentLevel!.speedMultiplier;
      return baseScrollSpeed * levelMultiplier;
    }
    
    // Legacy fallback
    final sectorMultiplier = _gameMode == GameMode.endless
        ? _endlessSpeedMultiplier
        : _currentSector.speedMultiplier;
    
    return baseScrollSpeed * sectorMultiplier;
  }

  /// Scroll speed for the sky layer (slowest)
  double get skyScrollSpeed => pipeScrollSpeed * skySpeedMultiplier;

  /// Scroll speed for the city layer (medium)
  double get cityScrollSpeed => pipeScrollSpeed * citySpeedMultiplier;

  /// Scroll speed for the foreground layer (fastest)
  double get foregroundScrollSpeed => pipeScrollSpeed * foregroundSpeedMultiplier;

  /// Current duration for the level/sector in seconds
  double get sectorDuration => _currentLevel?.durationSeconds ?? _currentSector.durationSeconds;

  /// Sets the current level for gameplay.
  void setLevel(Level level) {
    _currentLevel = level;
    _gameMode = level.isEndless ? GameMode.endless : GameMode.story;
    
    // Update legacy sector based on level's sector number
    _currentSector = switch (level.sectorNumber) {
      1 => Sector.suburbs,
      2 => Sector.downtown,
      _ => Sector.industrial,
    };
    
    _endlessModeTime = 0.0;
    _endlessSpeedMultiplier = level.isEndless ? 1.0 : level.speedMultiplier;
    
    // Ensure game is not paused when starting a new level
    // This fixes the freeze when restarting from pause menu or selecting a level
    _isPaused = false;
  }

  /// Sets the current sector for story mode (legacy).
  void setSector(Sector sector) {
    _gameMode = GameMode.story;
    _currentSector = sector;
    _currentLevel = LevelConfig.getFirstLevelOfSector(sector.number);
    _endlessModeTime = 0.0;
    _endlessSpeedMultiplier = 1.0;
  }

  /// Starts endless mode (legacy).
  void startEndlessMode() {
    setLevel(LevelConfig.endless);
  }

  /// Pauses the difficulty controller (stops scrolling).
  void pause() {
    _isPaused = true;
  }

  /// Resumes the difficulty controller.
  void resume() {
    _isPaused = false;
  }

  /// Resets to initial state.
  void reset() {
    _currentSector = Sector.suburbs;
    _currentLevel = null;
    _gameMode = GameMode.story;
    _endlessModeTime = 0.0;
    _endlessSpeedMultiplier = 1.0;
    _isPaused = false;
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    if (_isPaused) return;
    
    // In endless mode, increase speed every 30 seconds
    if (_gameMode == GameMode.endless) {
      _endlessModeTime += dt;
      
      // Calculate how many 30-second intervals have passed
      final intervals = (_endlessModeTime / endlessSpeedIncreaseInterval).floor();
      
      // Each interval adds 10% to the speed
      _endlessSpeedMultiplier = 1.0 + (intervals * endlessSpeedIncreasePercent);
    }
  }
}

