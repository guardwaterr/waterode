import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/asset_loader.dart';
import '../../game/water_guard_game.dart';

/// Splash screen overlay with asset loading and fade animation.
/// 
/// From the Implementation Plan (5.1 Splash Screen):
/// - Display developer logo with fade-in animation
/// - Pre-load all game assets in the background
/// - After assets loaded (minimum 2 seconds display), transition to Main Menu
class SplashOverlay extends StatefulWidget {
  final WaterGuardGame game;

  const SplashOverlay({
    super.key,
    required this.game,
  });

  @override
  State<SplashOverlay> createState() => _SplashOverlayState();
}

class _SplashOverlayState extends State<SplashOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  
  double _loadingProgress = 0.0;
  bool _assetsLoaded = false;
  bool _minimumTimeElapsed = false;
  
  /// Minimum splash screen display time in seconds
  static const double _minimumDisplayTime = 2.0;

  @override
  void initState() {
    super.initState();
    
    // Fade animation for logo
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );
    
    // Start fade-in
    _fadeController.forward();
    
    // Start asset loading
    _loadAssets();
    
    // Start minimum time countdown
    _startMinimumTimer();
  }

  Future<void> _loadAssets() async {
    final assetLoader = AssetLoader();
    
    await for (final progress in assetLoader.loadAllAssets()) {
      if (!mounted) return;
      
      setState(() {
        _loadingProgress = progress;
      });
    }
    
    // Initialize game components now that assets are loaded
    await widget.game.initializeComponents();
    
    _assetsLoaded = true;
    _checkTransition();
  }

  void _startMinimumTimer() {
    Future.delayed(
      Duration(milliseconds: (_minimumDisplayTime * 1000).round()),
      () {
        if (!mounted) return;
        _minimumTimeElapsed = true;
        _checkTransition();
      },
    );
  }

  void _checkTransition() {
    if (_assetsLoaded && _minimumTimeElapsed) {
      _transitionToMainMenu();
    }
  }

  void _transitionToMainMenu() {
    // Fade out and transition
    _fadeController.reverse().then((_) {
      if (mounted) {
        widget.game.showOverlay(WaterGuardGame.mainMenuOverlay);
      }
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.hydroBlue,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Game logo
              Image.asset(
                'assets/images/logo.png',
                width: 300,
                height: 300,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Column(
                  children: [
                    const Icon(
                      Icons.water_drop,
                      size: 120,
                      color: AppColors.pureWhite,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'WATER GUARD',
                      style: AppTextStyles.logo,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 48),
              // Loading progress bar
              SizedBox(
                width: 250,
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _loadingProgress,
                        backgroundColor: AppColors.industrialSlate,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.pureWhite,
                        ),
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _assetsLoaded ? 'Ready!' : 'Loading assets...',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.pureWhite,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${(_loadingProgress * 100).round()}%',
                      style: AppTextStyles.subtitle.copyWith(
                        color: AppColors.pureWhite.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

