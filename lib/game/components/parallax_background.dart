import 'package:flame/components.dart';
import 'package:flame/flame.dart';

import '../controllers/difficulty_controller.dart';
import '../water_guard_game.dart';

/// A single parallax layer that tiles seamlessly as it scrolls.
class ParallaxLayer extends PositionComponent with HasGameReference<WaterGuardGame> {
  final String imagePath;
  final double Function() getScrollSpeed;
  
  late Sprite _sprite;
  late double _spriteWidth;
  double _scrollOffset = 0.0;

  ParallaxLayer({
    required this.imagePath,
    required this.getScrollSpeed,
  });

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    final image = Flame.images.fromCache(imagePath);
    _sprite = Sprite(image);
    
    // Scale sprite to fill the game height
    final gameHeight = WaterGuardGame.gameHeight;
    final scale = gameHeight / image.height;
    _spriteWidth = image.width * scale;
    
    // Set size to cover the full game area
    size = Vector2(WaterGuardGame.gameWidth, gameHeight);
  }

  @override
  void render(canvas) {
    super.render(canvas);
    
    final gameWidth = WaterGuardGame.gameWidth;
    final gameHeight = WaterGuardGame.gameHeight;
    
    // Calculate the starting position based on scroll offset
    // Normalize offset to be within sprite width
    final normalizedOffset = _scrollOffset % _spriteWidth;
    
    // Draw enough sprites to cover the screen plus overflow
    var x = -normalizedOffset;
    while (x < gameWidth) {
      _sprite.render(
        canvas,
        position: Vector2(x, 0),
        size: Vector2(_spriteWidth, gameHeight),
      );
      x += _spriteWidth;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    // Scroll from right to left (increase offset)
    _scrollOffset += getScrollSpeed() * dt;
    
    // Reset offset when it gets too large to prevent floating point issues
    if (_scrollOffset > _spriteWidth * 2) {
      _scrollOffset -= _spriteWidth;
    }
  }
}

/// A 3-layer parallax background system.
/// 
/// Layers:
/// - Layer 1 (Back): Sky — scrolls slowest
/// - Layer 2 (Middle): City silhouette — scrolls at medium speed
/// - Layer 3 (Front): Foreground grass/fences — scrolls fastest
/// 
/// Each layer tiles seamlessly as it scrolls.
/// Background scroll speed is relative to the pipe scroll speed.
class ParallaxBackground extends PositionComponent with HasGameReference<WaterGuardGame> {
  late DifficultyController _difficultyController;
  
  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // Get the difficulty controller from the game
    _difficultyController = game.difficultyController;
    
    // Add the three parallax layers in order (back to front)
    await addAll([
      // Layer 1: Sky (slowest)
      ParallaxLayer(
        imagePath: 'bg_sky.png',
        getScrollSpeed: () => _difficultyController.skyScrollSpeed,
      )..priority = 0,
      
      // Layer 2: City silhouette (medium)
      ParallaxLayer(
        imagePath: 'bg_city.png',
        getScrollSpeed: () => _difficultyController.cityScrollSpeed,
      )..priority = 1,
      
      // Layer 3: Foreground grass (fastest)
      ParallaxLayer(
        imagePath: 'bg_foreground.png',
        getScrollSpeed: () => _difficultyController.foregroundScrollSpeed,
      )..priority = 2,
    ]);
  }
}

