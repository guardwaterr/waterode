import '../components/hazards/hazards.dart';

/// Represents a game level with all its difficulty parameters.
/// 
/// ## Difficulty System
/// 
/// The core gameplay loop is based on the drain rate system:
/// 1. Tank starts at 100%
/// 2. Each active hazard drains the tank at its specific rate
/// 3. Player must fix hazards to reduce drain and survive until time runs out
/// 
/// ### Hazard Drain Rates
/// - Leak: 0.8%/sec (small, easy to fix with tap)
/// - Crack: 1.2%/sec (medium, requires swipe)
/// - Valve: 2.0%/sec (large, requires hold)
/// 
/// ### Level Difficulty Factors
/// - **Spawn Interval**: Lower = more hazards = higher total drain
/// - **Speed Multiplier**: Faster = less time to fix each hazard
/// - **Available Types**: More types = varied drain rates and gestures
/// - **Clusters**: Multiple hazards spawn together = spike in drain
/// 
/// ### Balance Example
/// With 3 leaks + 1 valve active: 3×0.8 + 1×2.0 = 4.4%/sec drain
/// At this rate, tank empties in ~23 seconds if nothing is fixed.
class Level {
  /// Unique identifier for this level (e.g., "1-1", "2-3", "endless")
  final String id;
  
  /// Display name for the level (e.g., "The Suburbs")
  final String name;
  
  /// Sector number (1, 2, or 3)
  final int sectorNumber;
  
  /// Sub-level within the sector (1, 2, or 3)
  final int subLevel;
  
  /// Speed multiplier relative to base speed (1.0 = 150 px/s)
  final double speedMultiplier;
  
  /// Time between hazard spawns in seconds
  final double spawnInterval;
  
  /// Available hazard types for this level
  final List<HazardType> availableTypes;
  
  /// Whether cluster spawns are enabled
  final bool clustersEnabled;
  
  /// Probability of cluster spawn (0.0 to 1.0)
  final double clusterProbability;
  
  /// Duration of the level in seconds
  final double durationSeconds;
  
  /// Whether this level is the endless mode
  final bool isEndless;

  const Level({
    required this.id,
    required this.name,
    required this.sectorNumber,
    required this.subLevel,
    required this.speedMultiplier,
    required this.spawnInterval,
    required this.availableTypes,
    this.clustersEnabled = false,
    this.clusterProbability = 0.0,
    required this.durationSeconds,
    this.isEndless = false,
  });

  /// Display string for the level (e.g., "1-1" or "ENDLESS")
  String get displayId => isEndless ? 'ENDLESS' : '$sectorNumber-$subLevel';
  
  /// Full display name (e.g., "Sector 1-1: The Suburbs")
  String get fullName => isEndless ? 'Endless Shift' : 'Sector $displayId: $name';
}

/// Predefined level configurations for the game.
/// 
/// ## Difficulty Progression
/// 
/// ### Sector 1: The Suburbs (Tutorial)
/// - Introduces tap gesture (leaks: 0.8%/s drain)
/// - Level 1-3 adds swipe gesture (cracks: 1.2%/s drain)
/// - Slow spawn rate, giving time to learn
/// - Est. max drain: 2-3%/s with active play
/// 
/// ### Sector 2: Downtown (Intermediate)
/// - Introduces hold gesture (valves: 2.0%/s drain)
/// - Faster spawn rate, requiring quicker reactions
/// - Clusters start appearing in 2-3
/// - Est. max drain: 4-6%/s
/// 
/// ### Sector 3: Industrial Zone (Hard)
/// - All hazard types, frequent spawns
/// - High cluster probability
/// - Fast pipe speed, minimal reaction time
/// - Est. max drain: 6-10%/s - requires constant fixing
class LevelConfig {
  LevelConfig._();
  
  // ==================== SECTOR 1: THE SUBURBS ====================
  // Tutorial sector - learn tap and swipe mechanics
  // Low drain rates, generous spawn intervals
  
  static const Level level1_1 = Level(
    id: '1-1',
    name: 'The Suburbs',
    sectorNumber: 1,
    subLevel: 1,
    speedMultiplier: 1.0,
    spawnInterval: 4.0,
    availableTypes: [HazardType.leak],
    durationSeconds: 30,
  );
  
  static const Level level1_2 = Level(
    id: '1-2',
    name: 'The Suburbs',
    sectorNumber: 1,
    subLevel: 2,
    speedMultiplier: 1.0,
    spawnInterval: 3.5,
    availableTypes: [HazardType.leak],
    durationSeconds: 35,
  );
  
  static const Level level1_3 = Level(
    id: '1-3',
    name: 'The Suburbs',
    sectorNumber: 1,
    subLevel: 3,
    speedMultiplier: 1.0,
    spawnInterval: 3.0,
    availableTypes: [HazardType.leak, HazardType.crack],
    durationSeconds: 40,
  );
  
  // ==================== SECTOR 2: DOWNTOWN ====================
  // Intermediate - introduce valves, faster pace
  
  static const Level level2_1 = Level(
    id: '2-1',
    name: 'Downtown',
    sectorNumber: 2,
    subLevel: 1,
    speedMultiplier: 1.2,
    spawnInterval: 3.0,
    availableTypes: [HazardType.leak, HazardType.crack, HazardType.valve],
    durationSeconds: 45,
  );
  
  static const Level level2_2 = Level(
    id: '2-2',
    name: 'Downtown',
    sectorNumber: 2,
    subLevel: 2,
    speedMultiplier: 1.35,
    spawnInterval: 2.5,
    availableTypes: [HazardType.leak, HazardType.crack, HazardType.valve],
    durationSeconds: 50,
  );
  
  static const Level level2_3 = Level(
    id: '2-3',
    name: 'Downtown',
    sectorNumber: 2,
    subLevel: 3,
    speedMultiplier: 1.5,
    spawnInterval: 2.0,
    availableTypes: [HazardType.leak, HazardType.crack, HazardType.valve],
    clustersEnabled: true,
    clusterProbability: 0.15,
    durationSeconds: 55,
  );
  
  // ==================== SECTOR 3: INDUSTRIAL ZONE ====================
  // Hard mode - maximum challenge
  
  static const Level level3_1 = Level(
    id: '3-1',
    name: 'Industrial Zone',
    sectorNumber: 3,
    subLevel: 1,
    speedMultiplier: 1.7,
    spawnInterval: 2.0,
    availableTypes: [HazardType.leak, HazardType.crack, HazardType.valve],
    clustersEnabled: true,
    clusterProbability: 0.2,
    durationSeconds: 60,
  );
  
  static const Level level3_2 = Level(
    id: '3-2',
    name: 'Industrial Zone',
    sectorNumber: 3,
    subLevel: 2,
    speedMultiplier: 1.85,
    spawnInterval: 1.7,
    availableTypes: [HazardType.leak, HazardType.crack, HazardType.valve],
    clustersEnabled: true,
    clusterProbability: 0.25,
    durationSeconds: 70,
  );
  
  static const Level level3_3 = Level(
    id: '3-3',
    name: 'Industrial Zone',
    sectorNumber: 3,
    subLevel: 3,
    speedMultiplier: 2.0,
    spawnInterval: 1.5,
    availableTypes: [HazardType.leak, HazardType.crack, HazardType.valve],
    clustersEnabled: true,
    clusterProbability: 0.3,
    durationSeconds: 80,
  );
  
  // ==================== ENDLESS MODE ====================
  
  static const Level endless = Level(
    id: 'endless',
    name: 'Endless Shift',
    sectorNumber: 4,
    subLevel: 1,
    speedMultiplier: 1.0, // Starts slow, increases over time
    spawnInterval: 2.5,
    availableTypes: [HazardType.leak, HazardType.crack, HazardType.valve],
    clustersEnabled: true,
    clusterProbability: 0.2,
    durationSeconds: 0, // No time limit
    isEndless: true,
  );
  
  /// All story mode levels in order
  static const List<Level> storyLevels = [
    level1_1, level1_2, level1_3,
    level2_1, level2_2, level2_3,
    level3_1, level3_2, level3_3,
  ];
  
  /// Get all levels for a specific sector
  static List<Level> getLevelsForSector(int sectorNumber) {
    return storyLevels.where((l) => l.sectorNumber == sectorNumber).toList();
  }
  
  /// Get level by ID
  static Level? getLevelById(String id) {
    if (id == 'endless') return endless;
    try {
      return storyLevels.firstWhere((l) => l.id == id);
    } catch (_) {
      return null;
    }
  }
  
  /// Get the next level after the given level
  static Level? getNextLevel(Level current) {
    if (current.isEndless) return null;
    
    final index = storyLevels.indexWhere((l) => l.id == current.id);
    if (index < 0 || index >= storyLevels.length - 1) return null;
    
    return storyLevels[index + 1];
  }
  
  /// Get the first level of a sector
  static Level getFirstLevelOfSector(int sectorNumber) {
    return storyLevels.firstWhere((l) => l.sectorNumber == sectorNumber);
  }
  
  /// Total number of story levels
  static int get totalLevels => storyLevels.length;
}
