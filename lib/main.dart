import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme/app_colors.dart';
import 'core/theme/app_text_styles.dart';
import 'game/water_guard_game.dart';
import 'ui/overlays/game_over_overlay.dart';
import 'ui/overlays/hud_overlay.dart';
import 'ui/overlays/level_select_overlay.dart';
import 'ui/overlays/main_menu_overlay.dart';
import 'ui/overlays/manual_overlay.dart';
import 'ui/overlays/pause_overlay.dart';
import 'ui/overlays/privacy_overlay.dart';
import 'ui/overlays/sector_complete_overlay.dart';
import 'ui/overlays/settings_overlay.dart';
import 'ui/overlays/splash_overlay.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Set preferred orientations for the game (landscape only per GDD)
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  
  // Set fullscreen mode
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  
  runApp(const WaterGuardApp());
}

class WaterGuardApp extends StatelessWidget {
  const WaterGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Water Guard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        // Use colors from Design Language
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.hydroBlue,
          primary: AppColors.hydroBlue,
          secondary: AppColors.actionOrange,
          error: AppColors.alertRed,
          surface: AppColors.pipelineGrey,
        ),
        // Use Baloo 2 as the default font
        fontFamily: 'Baloo2',
        useMaterial3: true,
      ),
      home: const GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late WaterGuardGame _game;

  @override
  void initState() {
    super.initState();
    _game = WaterGuardGame();
  }

  /// Track the last position for drag end events
  Offset? _lastDragPosition;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // Tap handling
        onTapDown: (details) => _game.handleTapDown(details.localPosition),
        onTapUp: (details) => _game.handleTapUp(details.localPosition),
        onTapCancel: () => _game.handleTapCancel(),
        
        // Drag/Pan handling
        onPanStart: (details) {
          _lastDragPosition = details.localPosition;
          _game.handleDragStart(details.localPosition);
        },
        onPanUpdate: (details) {
          _lastDragPosition = details.localPosition;
          _game.handleDragUpdate(details.localPosition);
        },
        onPanEnd: (details) {
          _game.handleDragEnd(_lastDragPosition ?? Offset.zero);
          _lastDragPosition = null;
        },
        onPanCancel: () {
          _game.handleDragCancel();
          _lastDragPosition = null;
        },
        
        child: GameWidget(
          game: _game,
          // Overlay builders for Flutter UI elements on top of the game
          overlayBuilderMap: {
            // Splash screen - loads assets and transitions to main menu
            WaterGuardGame.splashOverlay: (context, game) =>
                SplashOverlay(game: game as WaterGuardGame),
            
            // Main menu - primary navigation hub
            WaterGuardGame.mainMenuOverlay: (context, game) =>
                MainMenuOverlay(game: game as WaterGuardGame),
            
            // Level selection - choose sector/level to play
            WaterGuardGame.levelSelectOverlay: (context, game) =>
                LevelSelectOverlay(game: game as WaterGuardGame),
            
            // HUD - displayed during gameplay
            WaterGuardGame.hudOverlay: (context, game) =>
                HudOverlay(game: game as WaterGuardGame),
            
            // Pause menu - shown when game is paused
            WaterGuardGame.pauseOverlay: (context, game) =>
                PauseOverlay(game: game as WaterGuardGame),
            
            // Game over - shown when reservoir reaches 0%
            WaterGuardGame.gameOverOverlay: (context, game) =>
                GameOverOverlay(game: game as WaterGuardGame),
            
            // Sector complete - shown when sector timer ends with health > 0
            WaterGuardGame.sectorCompleteOverlay: (context, game) =>
                SectorCompleteOverlay(game: game as WaterGuardGame),
            
            // Manual/Tutorial - how to play screen
            WaterGuardGame.tutorialOverlay: (context, game) =>
                ManualOverlay(game: game as WaterGuardGame),
            
            // Settings/Toolbox - music and SFX toggles
            WaterGuardGame.settingsOverlay: (context, game) =>
                SettingsOverlay(game: game as WaterGuardGame),
            
            // Privacy policy screen
            WaterGuardGame.privacyOverlay: (context, game) =>
                PrivacyOverlay(game: game as WaterGuardGame),
          },
          // Start with splash overlay
          initialActiveOverlays: const [WaterGuardGame.splashOverlay],
          loadingBuilder: (context) => Container(
            color: AppColors.hydroBlue,
            child: const Center(
              child: CircularProgressIndicator(
                color: AppColors.pureWhite,
              ),
            ),
          ),
          errorBuilder: (context, error) => Container(
            color: AppColors.alertRed,
            child: Center(
              child: Text(
                'Error loading game: $error',
                style: AppTextStyles.body.copyWith(color: AppColors.pureWhite),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
