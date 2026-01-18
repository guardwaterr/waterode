import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'components/effects/effects.dart';
import 'components/gesture_handler.dart';
import 'components/hazards/hazards.dart';
import 'components/parallax_background.dart';
import 'components/pipe_manager.dart';
import 'controllers/audio_controller.dart';
import 'controllers/difficulty_controller.dart';
import 'controllers/game_state_controller.dart';
import 'controllers/hazard_spawner.dart';
import 'controllers/level_config.dart';

/// The main game class for Water Guard.
/// 
/// This class hosts all game components and provides:
/// - Camera/viewport configuration for consistent aspect ratio
/// - Overlay support for Flutter UI elements (HUD, menus)
/// - Game world with parallax background and scrolling pipeline
/// - Hazard system with gesture detection (Phase 3)
/// - Game state management with scoring and win/loss conditions (Phase 4)
/// - Audio integration for music and sound effects (Phase 6)
class WaterGuardGame extends FlameGame {
  /// Target game resolution for consistent aspect ratio.
  /// 16:9 landscape ratio optimized for mobile devices.
  static const double gameWidth = 1920;
  static const double gameHeight = 1080;
  
  /// Overlay identifiers for Flutter UI elements.
  static const String splashOverlay = 'splash';
  static const String mainMenuOverlay = 'mainMenu';
  static const String levelSelectOverlay = 'levelSelect';
  static const String hudOverlay = 'hud';
  static const String pauseOverlay = 'pause';
  static const String gameOverOverlay = 'gameOver';
  static const String sectorCompleteOverlay = 'sectorComplete';
  static const String tutorialOverlay = 'tutorial';
  static const String settingsOverlay = 'settings';
  static const String privacyOverlay = 'privacy';

  /// Controllers
  late DifficultyController difficultyController;
  late HazardSpawner hazardSpawner;
  late GameStateController gameStateController;
  late AudioController audioController;
  
  /// Components
  late ParallaxBackground parallaxBackground;
  late PipeManager pipeManager;
  late GestureHandler gestureHandler;
  
  /// Whether gesture handling is enabled (disabled during menus)
  bool gesturesEnabled = false;
  
  /// Track if low health alarm is active (to avoid repeatedly triggering)
  bool _lowHealthAlarmActive = false;

  /// Whether the game components have been initialized
  bool _componentsInitialized = false;
  
  /// Current level being played (null if not in game)
  Level? currentLevel;
  
  WaterGuardGame() : super();

  @override
  Color backgroundColor() => AppColors.hydroBlue;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // Configure camera for fixed resolution viewport
    // This ensures consistent gameplay across different screen sizes
    camera.viewfinder.anchor = Anchor.topLeft;
  }
  
  /// Initializes all game components. Must be called AFTER assets are loaded.
  /// Called from SplashOverlay after AssetLoader completes.
  Future<void> initializeComponents() async {
    if (_componentsInitialized) return;
    _componentsInitialized = true;
    
    // Add the audio controller (Phase 6)
    audioController = AudioController()
      ..priority = -100; // Low priority - just needs update loop
    await world.add(audioController);
    
    // Register audio controller with AudioService for widget access
    AudioService().setController(audioController);
    
    // Add the difficulty controller (manages scroll speeds)
    difficultyController = DifficultyController();
    await world.add(difficultyController);
    
    // Add the parallax background (3 layers: sky, city, foreground)
    parallaxBackground = ParallaxBackground()
      ..priority = 0;
    await world.add(parallaxBackground);
    
    // Add the pipe manager (handles pipe scrolling and recycling)
    pipeManager = PipeManager()
      ..priority = 10;
    await world.add(pipeManager);
    
    // Add the hazard spawner (Phase 3)
    hazardSpawner = HazardSpawner()
      ..priority = 15;
    await world.add(hazardSpawner);
    
    // Add the gesture handler (Phase 3)
    gestureHandler = GestureHandler()
      ..priority = 100;
    await world.add(gestureHandler);
    
    // Add the game state controller (Phase 4)
    gameStateController = GameStateController()
      ..priority = 200;
    await world.add(gameStateController);
    
    // Set up callbacks for visual and audio effects
    _setupCallbacks();
  }

  /// Sets up callbacks for game events.
  void _setupCallbacks() {
    // When a hazard is fixed via gesture handler - play sound
    gestureHandler.onHazardFixed = _onHazardFixedWithEffects;
    
    // Score awarded callback for visual effects
    gameStateController.onScoreAwarded = _onScoreAwarded;
    
    // Low tank callback for alarm sound
    gameStateController.onLowTank = _onLowTank;
    
    // Tank level changed callback for alarm management
    gameStateController.onTankLevelChanged = _onTankLevelChanged;
    
    // Game over callback for failure sound
    gameStateController.onGameOver = _onGameOver;
    
    // Level complete callback for victory sound
    gameStateController.onSectorComplete = _onSectorComplete;
  }

  /// Called when a hazard is fixed - creates visual effects and plays sound.
  void _onHazardFixedWithEffects(Hazard hazard) {
    // Play the appropriate fix sound based on hazard type
    audioController.playFixSound(hazard.type);
  }

  /// Called when score is awarded - creates floating text and sparkle effects.
  void _onScoreAwarded(int points, Vector2 position, bool isQuickFix) {
    // Create floating score text
    final scoreText = FloatingScoreText(
      points: points,
      position: position.clone(),
      isQuickFix: isQuickFix,
    )..priority = 50;
    world.add(scoreText);
    
    // Create sparkle effect
    final sparkle = SparkleEffect(
      position: position.clone(),
    )..priority = 49;
    world.add(sparkle);
  }

  /// Called when tank enters low state (below 30%).
  void _onLowTank() {
    if (!_lowHealthAlarmActive) {
      _lowHealthAlarmActive = true;
      audioController.onLowHealth();
    }
  }

  /// Called when tank level changes - manages alarm state.
  void _onTankLevelChanged(double level, bool isDrain) {
    // If tank is restored above 30%, stop the alarm
    if (level > GameStateController.lowTankThreshold && _lowHealthAlarmActive) {
      _lowHealthAlarmActive = false;
      audioController.onHealthRestored();
    }
  }

  /// Called when game is over - plays failure sound.
  void _onGameOver(int finalScore) {
    _lowHealthAlarmActive = false;
    audioController.onGameOver();
  }

  /// Called when sector is completed - plays victory sound.
  void _onSectorComplete(
    Sector sector,
    int score,
    int hazardsFixed,
    int ecoRating,
    double reservoirRemaining,
  ) {
    _lowHealthAlarmActive = false;
    audioController.onSectorComplete();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    
    // Scale the camera to fit the game area while maintaining aspect ratio
    final scaleX = size.x / gameWidth;
    final scaleY = size.y / gameHeight;
    final scale = scaleX < scaleY ? scaleX : scaleY;
    
    camera.viewfinder.zoom = scale;
    
    // Center the game view if there's letterboxing
    final scaledWidth = gameWidth * scale;
    final scaledHeight = gameHeight * scale;
    final offsetX = (size.x - scaledWidth) / 2;
    final offsetY = (size.y - scaledHeight) / 2;
    
    camera.viewport.position = Vector2(-offsetX / scale, -offsetY / scale);
  }

  // ---------- GESTURE HANDLING (Phase 3) ----------
  // Gestures are handled via the main.dart GestureDetector wrapper
  // and forwarded to these methods.
  
  /// Converts screen position to game world position.
  Vector2 screenToWorld(Vector2 screenPos) {
    return camera.globalToLocal(screenPos);
  }

  /// Handle tap down event (called from main.dart).
  void handleTapDown(Offset position) {
    if (!gesturesEnabled) return;
    
    final worldPos = screenToWorld(Vector2(position.dx, position.dy));
    gestureHandler.handleTapDown(worldPos);
  }

  /// Handle tap up event (called from main.dart).
  void handleTapUp(Offset position) {
    if (!gesturesEnabled) return;
    
    final worldPos = screenToWorld(Vector2(position.dx, position.dy));
    gestureHandler.handleTapUp(worldPos);
  }

  /// Handle tap cancel event (called from main.dart).
  void handleTapCancel() {
    if (!gesturesEnabled) return;
    
    gestureHandler.handleTapCancel();
  }

  /// Handle drag start event (called from main.dart).
  void handleDragStart(Offset position) {
    if (!gesturesEnabled) return;
    
    final worldPos = screenToWorld(Vector2(position.dx, position.dy));
    gestureHandler.handleDragStart(worldPos);
  }

  /// Handle drag update event (called from main.dart).
  void handleDragUpdate(Offset position) {
    if (!gesturesEnabled) return;
    
    final worldPos = screenToWorld(Vector2(position.dx, position.dy));
    gestureHandler.handleDragUpdate(worldPos);
  }

  /// Handle drag end event (called from main.dart).
  void handleDragEnd(Offset position) {
    if (!gesturesEnabled) return;
    
    final worldPos = screenToWorld(Vector2(position.dx, position.dy));
    gestureHandler.handleDragEnd(worldPos);
  }

  /// Handle drag cancel event (called from main.dart).
  void handleDragCancel() {
    if (!gesturesEnabled) return;
    
    gestureHandler.handleDragCancel();
  }

  // ---------- OVERLAY MANAGEMENT ----------

  /// Shows the specified overlay and hides all others.
  void showOverlay(String overlayName) {
    overlays.removeAll(overlays.activeOverlays.toList());
    overlays.add(overlayName);
  }

  /// Adds an overlay without removing others.
  void addOverlay(String overlayName) {
    overlays.add(overlayName);
  }

  /// Removes a specific overlay.
  void removeOverlay(String overlayName) {
    overlays.remove(overlayName);
  }

  /// Checks if an overlay is currently active.
  bool isOverlayActive(String overlayName) {
    return overlays.isActive(overlayName);
  }

  // ---------- GAME STATE MANAGEMENT ----------

  /// Starts a new game at the specified sector (legacy method for compatibility).
  void startGame({Sector sector = Sector.suburbs}) {
    // Convert sector to level for the new system
    final level = LevelConfig.getFirstLevelOfSector(sector.number);
    startGameWithLevel(level);
  }
  
  /// Starts a new game with the specified level configuration.
  void startGameWithLevel(Level level) {
    currentLevel = level;
    
    // Configure difficulty based on level
    difficultyController.setLevel(level);
    
    // Configure hazard spawner based on level
    hazardSpawner.setLevel(level);
    
    pipeManager.reset();
    hazardSpawner.reset();
    gestureHandler.reset();
    gameStateController.startLevel(level);
    
    // Enable gesture handling during gameplay
    gesturesEnabled = true;
    
    // Reset alarm state and start BGM (Phase 6)
    _lowHealthAlarmActive = false;
    audioController.onGameStart();
    
    // Show the HUD overlay
    showOverlay(hudOverlay);
  }

  /// Starts endless mode.
  void startEndlessMode() {
    startGameWithLevel(LevelConfig.endless);
  }

  /// Continues to the next level.
  void continueToNextSector() {
    if (currentLevel == null) {
      stopGame();
      return;
    }
    
    final nextLevel = LevelConfig.getNextLevel(currentLevel!);
    
    if (nextLevel != null) {
      currentLevel = nextLevel;
      difficultyController.setLevel(nextLevel);
      hazardSpawner.setLevel(nextLevel);
      pipeManager.reset();
      hazardSpawner.reset();
      gestureHandler.reset();
      gameStateController.continueToNextLevel(nextLevel);
      difficultyController.resume();
      
      gesturesEnabled = true;
      
      // Reset alarm state for new level
      _lowHealthAlarmActive = false;
      
      showOverlay(hudOverlay);
    } else {
      // All levels complete - go to main menu
      stopGame();
    }
  }

  /// Restarts the current level.
  void restartSector() {
    if (currentLevel != null) {
      startGameWithLevel(currentLevel!);
    } else {
      startGame();
    }
  }

  /// Pauses the game.
  void pauseGame() {
    difficultyController.pause();
    gesturesEnabled = false;
    
    // Lower BGM volume and stop alarm during pause (Phase 6)
    audioController.onGamePause();
    
    addOverlay(pauseOverlay);
  }

  /// Resumes the game.
  void resumeGame() {
    difficultyController.resume();
    gesturesEnabled = true;
    
    // Restore BGM volume (Phase 6)
    audioController.onGameResume();
    
    // Restart alarm if health is still low
    if (gameStateController.isLowHealth && !_lowHealthAlarmActive) {
      _lowHealthAlarmActive = true;
      audioController.onLowHealth();
    }
    
    removeOverlay(pauseOverlay);
  }

  /// Resets the game to initial state.
  void resetGame() {
    difficultyController.reset();
    pipeManager.reset();
    hazardSpawner.reset();
    gestureHandler.reset();
    gameStateController.reset();
    gesturesEnabled = false;
    _lowHealthAlarmActive = false;
  }
  
  /// Stops the game and returns to menu.
  void stopGame() {
    gesturesEnabled = false;
    difficultyController.pause();
    gameStateController.reset();
    _lowHealthAlarmActive = false;
    
    // Stop all gameplay audio (Phase 6)
    audioController.onGameEnd();
    
    showOverlay(mainMenuOverlay);
  }
}
