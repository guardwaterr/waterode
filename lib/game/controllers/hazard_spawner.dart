import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../components/hazards/hazards.dart';
import '../components/pipe_manager.dart';
import '../components/pipe_segment.dart';
import '../water_guard_game.dart';
import 'difficulty_controller.dart';
import 'level_config.dart';

/// Configuration for hazard spawning per sector.
class SpawnConfig {
  /// Time between hazard spawns in seconds
  final double spawnInterval;
  
  /// Available hazard types for this sector
  final List<HazardType> availableTypes;
  
  /// Whether cluster spawns are enabled (two hazards close together)
  final bool clustersEnabled;
  
  /// Probability of cluster spawn (0.0 to 1.0)
  final double clusterProbability;

  const SpawnConfig({
    required this.spawnInterval,
    required this.availableTypes,
    this.clustersEnabled = false,
    this.clusterProbability = 0.0,
  });
}

/// Manages hazard spawning based on sector difficulty.
/// 
/// Spawn timing from the Implementation Plan:
/// - Sector 1: One hazard every 3 seconds, only leaks and cracks
/// - Sector 2: One hazard every 2 seconds, all three types
/// - Sector 3: One hazard every 1.5 seconds, all three types with cluster spawns
/// 
/// Hazards spawn at the right edge of the screen, attached to pipe segments.
class HazardSpawner extends Component with HasGameReference<WaterGuardGame> {
  /// Random number generator for spawn logic
  final Random _random = Random();
  
  /// Time since last hazard spawn
  double _timeSinceLastSpawn = 0.0;
  
  /// Reference to difficulty controller
  late DifficultyController _difficultyController;
  
  /// Reference to pipe manager
  late PipeManager _pipeManager;
  
  /// Current level configuration
  Level? _currentLevel;
  
  /// List of all active hazards
  final List<Hazard> _activeHazards = [];
  
  /// Callback when hazard is fixed
  void Function(Hazard hazard)? onHazardFixed;
  
  /// Callback when hazard exits unfixed
  void Function(Hazard hazard)? onHazardExitedUnfixed;
  
  /// Spawn configurations per sector
  static const Map<Sector, SpawnConfig> _spawnConfigs = {
    Sector.suburbs: SpawnConfig(
      spawnInterval: 3.0,
      availableTypes: [HazardType.leak, HazardType.crack],
      clustersEnabled: false,
    ),
    Sector.downtown: SpawnConfig(
      spawnInterval: 2.0,
      availableTypes: [HazardType.leak, HazardType.crack, HazardType.valve],
      clustersEnabled: false,
    ),
    Sector.industrial: SpawnConfig(
      spawnInterval: 1.5,
      availableTypes: [HazardType.leak, HazardType.crack, HazardType.valve],
      clustersEnabled: true,
      clusterProbability: 0.3,
    ),
  };
  
  /// Endless mode spawn config
  static const SpawnConfig _endlessConfig = SpawnConfig(
    spawnInterval: 2.5, // Base interval, will decrease over time
    availableTypes: [HazardType.leak, HazardType.crack, HazardType.valve],
    clustersEnabled: true,
    clusterProbability: 0.2,
  );

  /// Gets all currently active hazards.
  List<Hazard> get activeHazards => 
      _activeHazards.where((h) => h.isActive).toList();

  /// Gets all hazards (including fixed ones still on screen).
  List<Hazard> get allHazards => List.unmodifiable(_activeHazards);

  /// Gets the total drain rate from all active hazards (% per second).
  /// This is the combined drain rate of all unfixed hazards on screen.
  double get totalDrainRate => 
      activeHazards.fold(0.0, (sum, h) => sum + h.drainRate);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    _difficultyController = game.difficultyController;
    _pipeManager = game.pipeManager;
  }

  /// Sets the current level configuration for spawning.
  void setLevel(Level level) {
    _currentLevel = level;
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    // Don't spawn if paused or no level is active
    if (_difficultyController.isPaused || _currentLevel == null) return;
    
    _timeSinceLastSpawn += dt;
    
    final config = _getSpawnConfig();
    final adjustedInterval = _getAdjustedSpawnInterval(config);
    
    if (_timeSinceLastSpawn >= adjustedInterval) {
      _spawnHazard(config);
      _timeSinceLastSpawn = 0.0;
      
      // Check for cluster spawn
      if (config.clustersEnabled && _random.nextDouble() < config.clusterProbability) {
        // Spawn a second hazard slightly delayed
        Future.delayed(const Duration(milliseconds: 300), () {
          if (isMounted) {
            _spawnHazard(config);
          }
        });
      }
    }
    
    // Clean up removed hazards from the list
    // Use isRemoving/isRemoved instead of !isMounted to avoid race condition
    // where hazards are removed before their onLoad() completes
    _activeHazards.removeWhere((h) => h.isRemoving || h.isRemoved);
  }

  /// Gets the spawn config for the current level or game mode/sector.
  SpawnConfig _getSpawnConfig() {
    // Use level config if available
    if (_currentLevel != null) {
      return SpawnConfig(
        spawnInterval: _currentLevel!.spawnInterval,
        availableTypes: _currentLevel!.availableTypes,
        clustersEnabled: _currentLevel!.clustersEnabled,
        clusterProbability: _currentLevel!.clusterProbability,
      );
    }
    
    // Legacy fallback
    if (_difficultyController.gameMode == GameMode.endless) {
      return _endlessConfig;
    }
    return _spawnConfigs[_difficultyController.currentSector] ?? 
           _spawnConfigs[Sector.suburbs]!;
  }

  /// Gets the adjusted spawn interval (for endless mode scaling).
  double _getAdjustedSpawnInterval(SpawnConfig config) {
    if (_difficultyController.gameMode == GameMode.endless) {
      // Spawn interval decreases as speed increases
      final speedMultiplier = _difficultyController.pipeScrollSpeed / 
                              DifficultyController.baseScrollSpeed;
      return config.spawnInterval / speedMultiplier;
    }
    return config.spawnInterval;
  }

  /// Spawns a hazard on the pipe.
  void _spawnHazard(SpawnConfig config) {
    // Pick a random hazard type
    final hazardType = config.availableTypes[
      _random.nextInt(config.availableTypes.length)
    ];
    
    // Find a pipe segment at the right edge of the screen
    final segment = _findSpawnSegment();
    if (segment == null) return;
    
    // Calculate offset on the pipe segment
    final offset = _calculateSpawnOffset(segment, hazardType);
    
    // Create the hazard
    final hazard = _createHazard(hazardType, segment, offset);
    
    // Set up callbacks
    hazard.onFixed = _onHazardFixed;
    hazard.onExitedUnfixed = _onHazardExitedUnfixed;
    
    // Add to the game world
    game.world.add(hazard);
    _activeHazards.add(hazard);
  }

  /// Finds a pipe segment suitable for spawning a hazard.
  PipeSegment? _findSpawnSegment() {
    final segments = _pipeManager.allSegments;
    if (segments.isEmpty) return null;
    
    // Find a segment at or near the right edge of the screen
    for (final segment in segments) {
      // Spawn on segments that are just entering the screen from the right
      if (segment.position.x >= WaterGuardGame.gameWidth * 0.8 &&
          segment.position.x < WaterGuardGame.gameWidth + 100) {
        return segment;
      }
    }
    
    // Fallback: find the rightmost visible segment
    PipeSegment? rightmost;
    for (final segment in segments) {
      if (segment.isVisible) {
        if (rightmost == null || 
            segment.position.x > rightmost.position.x) {
          rightmost = segment;
        }
      }
    }
    
    return rightmost;
  }

  /// Calculates the spawn offset on the pipe segment.
  Vector2 _calculateSpawnOffset(PipeSegment segment, HazardType type) {
    // Random X offset within the segment (avoiding edges)
    final xOffset = _random.nextDouble() * (segment.size.x * 0.6) + 
                    segment.size.x * 0.2;
    
    // Y offset to place hazard on top of the pipe
    // Hazards sit on top of the pipe
    double yOffset;
    switch (type) {
      case HazardType.leak:
        // Leak sprays upward, positioned at top of pipe
        yOffset = -LeakHazard.hazardSize.y * 0.4;
      case HazardType.crack:
        // Crack appears on the pipe surface
        yOffset = -CrackHazard.hazardSize.y * 0.3;
      case HazardType.valve:
        // Valve sits on top of pipe
        yOffset = -ValveHazard.hazardSize.y * 0.5;
    }
    
    return Vector2(xOffset, yOffset);
  }

  /// Creates a hazard of the specified type.
  Hazard _createHazard(HazardType type, PipeSegment segment, Vector2 offset) {
    switch (type) {
      case HazardType.leak:
        return LeakHazard(
          pipeSegment: segment,
          offsetOnPipe: offset,
        )..priority = 20;
      case HazardType.crack:
        return CrackHazard(
          pipeSegment: segment,
          offsetOnPipe: offset,
        )..priority = 20;
      case HazardType.valve:
        return ValveHazard(
          pipeSegment: segment,
          offsetOnPipe: offset,
        )..priority = 20;
    }
  }

  /// Called when a hazard is fixed.
  void _onHazardFixed(Hazard hazard) {
    onHazardFixed?.call(hazard);
  }

  /// Called when a hazard exits the screen unfixed.
  void _onHazardExitedUnfixed(Hazard hazard) {
    onHazardExitedUnfixed?.call(hazard);
  }

  /// Resets the spawner to initial state.
  void reset() {
    _timeSinceLastSpawn = 0.0;
    
    // Remove all hazards
    for (final hazard in _activeHazards) {
      hazard.removeFromParent();
    }
    _activeHazards.clear();
    
    // Note: Don't clear _currentLevel here - it's set by setLevel()
  }

  /// Attempts to fix a hazard at the given position with the given input type.
  /// Returns the hazard if one was fixed, null otherwise.
  Hazard? attemptFixAt(Vector2 worldPosition, HazardInputType inputType) {
    for (final hazard in _activeHazards) {
      if (!hazard.isActive) continue;
      
      // Check if position is within the hazard's bounds (enlarged hitbox)
      final enlargedSize = hazard.size * Hazard.hitboxEnlargementFactor;
      final enlargedOffset = (enlargedSize - hazard.size) / 2;
      
      final hitboxRect = Rect.fromLTWH(
        hazard.position.x - enlargedOffset.x,
        hazard.position.y - enlargedOffset.y,
        enlargedSize.x,
        enlargedSize.y,
      );
      
      if (hitboxRect.contains(Offset(worldPosition.x, worldPosition.y))) {
        if (hazard.attemptFix(inputType)) {
          return hazard;
        }
      }
    }
    return null;
  }

  /// Gets the valve hazard at the given position, if any.
  ValveHazard? getValveAt(Vector2 worldPosition) {
    for (final hazard in _activeHazards) {
      if (hazard is! ValveHazard || !hazard.isActive) continue;
      
      final enlargedSize = hazard.size * Hazard.hitboxEnlargementFactor;
      final enlargedOffset = (enlargedSize - hazard.size) / 2;
      
      final hitboxRect = Rect.fromLTWH(
        hazard.position.x - enlargedOffset.x,
        hazard.position.y - enlargedOffset.y,
        enlargedSize.x,
        enlargedSize.y,
      );
      
      if (hitboxRect.contains(Offset(worldPosition.x, worldPosition.y))) {
        return hazard;
      }
    }
    return null;
  }
}

