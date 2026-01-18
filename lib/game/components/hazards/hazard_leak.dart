import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/flame.dart';
import 'package:flutter/animation.dart';

import 'hazard.dart';

/// Pin-Hole Leak hazard.
/// 
/// Visual: Animated water spray (looping animation using 4 frames)
/// Input: Single tap anywhere on the hazard
/// Fix feedback: Tape patch sprite replaces the leak animation
class LeakHazard extends Hazard {
  /// Animation component for the water spray
  late SpriteAnimationComponent _animationComponent;
  
  /// Fix sprite (tape patch)
  late SpriteComponent _fixSprite;
  
  /// Animation frame duration for leak animation
  static const double frameTime = 0.15;
  
  /// Size of the leak hazard
  static final Vector2 hazardSize = Vector2(80, 100);

  LeakHazard({
    required super.pipeSegment,
    required super.offsetOnPipe,
  }) : super(
    type: HazardType.leak,
    size: hazardSize,
  );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // Create leak animation from 4 frames
    final frames = [
      Flame.images.fromCache('hazard_leak_1.png'),
      Flame.images.fromCache('hazard_leak_2.png'),
      Flame.images.fromCache('hazard_leak_3.png'),
      Flame.images.fromCache('hazard_leak_4.png'),
    ];
    
    final animation = SpriteAnimation.spriteList(
      frames.map((img) => Sprite(img)).toList(),
      stepTime: frameTime,
      loop: true,
    );
    
    _animationComponent = SpriteAnimationComponent(
      animation: animation,
      size: size,
      anchor: Anchor.center,
      position: size / 2,
    );
    await add(_animationComponent);
    
    // Pre-load fix sprite (hidden initially)
    final fixImage = Flame.images.fromCache('fix_tape.png');
    _fixSprite = SpriteComponent(
      sprite: Sprite(fixImage),
      size: size,
      anchor: Anchor.center,
      position: size / 2,
    )..opacity = 0;
    await add(_fixSprite);
    
    // Add enlarged hitbox for tap detection
    await add(createEnlargedHitbox());
  }

  @override
  bool canBeFixedWith(HazardInputType inputType) {
    return inputType == HazardInputType.tap;
  }

  @override
  void onFixComplete() {
    // Hide the leak animation
    _animationComponent.opacity = 0;
    
    // Show the tape patch with scale animation
    _fixSprite.opacity = 1;
    _fixSprite.scale = Vector2.zero();
    
    // Animate the fix sprite appearing
    _fixSprite.add(
      ScaleEffect.to(
        Vector2.all(1.0),
        EffectController(duration: 0.2, curve: Curves.easeOutBack),
      ),
    );
  }
}

