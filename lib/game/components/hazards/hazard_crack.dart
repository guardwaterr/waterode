import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/flame.dart';
import 'package:flutter/animation.dart';

import 'hazard.dart';

/// Stress Crack hazard.
/// 
/// Visual: Static jagged crack sprite
/// Input: Swipe gesture along the crack direction
/// Fix feedback: Weld seam sprite overlays the crack
class CrackHazard extends Hazard {
  /// Crack sprite component
  late SpriteComponent _crackSprite;
  
  /// Fix sprite (weld seam)
  late SpriteComponent _fixSprite;
  
  /// Size of the crack hazard
  static final Vector2 hazardSize = Vector2(100, 60);
  
  /// Minimum swipe distance required to fix the crack (in pixels)
  static const double minSwipeDistance = 50.0;

  CrackHazard({
    required super.pipeSegment,
    required super.offsetOnPipe,
  }) : super(
    type: HazardType.crack,
    size: hazardSize,
  );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // Load crack sprite
    final crackImage = Flame.images.fromCache('hazard_crack.png');
    _crackSprite = SpriteComponent(
      sprite: Sprite(crackImage),
      size: size,
      anchor: Anchor.center,
      position: size / 2,
    );
    await add(_crackSprite);
    
    // Pre-load fix sprite (hidden initially)
    final fixImage = Flame.images.fromCache('fix_weld.png');
    _fixSprite = SpriteComponent(
      sprite: Sprite(fixImage),
      size: size,
      anchor: Anchor.center,
      position: size / 2,
    )..opacity = 0;
    await add(_fixSprite);
    
    // Add enlarged hitbox for swipe detection
    await add(createEnlargedHitbox());
  }

  @override
  bool canBeFixedWith(HazardInputType inputType) {
    return inputType == HazardInputType.swipe;
  }

  /// Track if this hazard's fix animation is playing
  bool _fixAnimationPlaying = false;
  double _fixAnimationTime = 0.0;
  static const double _crackFadeDuration = 0.2;

  @override
  void onFixComplete() {
    // Start the fix animation
    _fixAnimationPlaying = true;
    _fixAnimationTime = 0.0;
    
    // Show the weld seam with scale animation
    _fixSprite.opacity = 1;
    _fixSprite.scale = Vector2(0.0, 1.0); // Start thin horizontally
    
    // Animate the weld appearing (horizontal scale in)
    _fixSprite.add(
      ScaleEffect.to(
        Vector2.all(1.0),
        EffectController(duration: 0.3, curve: Curves.easeOut),
      ),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    // Handle manual crack fade animation
    if (_fixAnimationPlaying) {
      _fixAnimationTime += dt;
      final progress = (_fixAnimationTime / _crackFadeDuration).clamp(0.0, 1.0);
      
      // Fade crack sprite from 1.0 to 0.3
      _crackSprite.opacity = 1.0 - (0.7 * progress);
      
      if (progress >= 1.0) {
        _fixAnimationPlaying = false;
      }
    }
  }
}

