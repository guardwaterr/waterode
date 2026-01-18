import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/flame.dart';
import 'package:flutter/animation.dart';

/// A sparkle particle burst effect shown when hazards are fixed.
/// 
/// From the Implementation Plan (4.3 Scoring Logic):
/// - Show sparkle particle effect at fix location
class SparkleEffect extends PositionComponent {
  /// Number of sparkle particles to spawn
  static const int particleCount = 8;
  
  /// Duration of the effect
  static const double effectDuration = 0.6;
  
  /// Maximum spread distance for particles
  static const double spreadDistance = 50.0;
  
  /// Size of each sparkle
  static const double sparkleSize = 24.0;

  final Random _random = Random();

  SparkleEffect({
    required Vector2 position,
  }) : super(
    position: position,
    anchor: Anchor.center,
  );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // Create multiple sparkle particles
    for (var i = 0; i < particleCount; i++) {
      final sparkle = _SparkleParticle(
        random: _random,
        spreadDistance: spreadDistance,
      );
      add(sparkle);
    }
    
    // Remove the effect after animation completes
    add(
      RemoveEffect(
        delay: effectDuration + 0.1,
      ),
    );
  }
}

/// A single sparkle particle that moves outward and fades.
class _SparkleParticle extends SpriteComponent {
  final Random random;
  final double spreadDistance;
  
  /// Track elapsed time for manual opacity fade
  double _elapsedTime = 0.0;

  _SparkleParticle({
    required this.random,
    required this.spreadDistance,
  }) : super(
    size: Vector2.all(SparkleEffect.sparkleSize),
    anchor: Anchor.center,
  );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // Load sparkle sprite
    final image = Flame.images.fromCache('particle_sparkle.png');
    sprite = Sprite(image);
    
    // Random angle for this particle
    final angle = random.nextDouble() * 2 * pi;
    final distance = spreadDistance * (0.5 + random.nextDouble() * 0.5);
    
    // Calculate end position
    final endOffset = Vector2(
      cos(angle) * distance,
      sin(angle) * distance,
    );
    
    // Start small and grow briefly, then shrink
    scale = Vector2.all(0.3);
    
    // Movement effect
    add(
      MoveByEffect(
        endOffset,
        EffectController(
          duration: SparkleEffect.effectDuration,
          curve: Curves.easeOut,
        ),
      ),
    );
    
    // Scale up then down
    add(
      SequenceEffect([
        ScaleEffect.to(
          Vector2.all(1.0),
          EffectController(
            duration: SparkleEffect.effectDuration * 0.3,
            curve: Curves.easeOut,
          ),
        ),
        ScaleEffect.to(
          Vector2.zero(),
          EffectController(
            duration: SparkleEffect.effectDuration * 0.7,
            curve: Curves.easeIn,
          ),
        ),
      ]),
    );
    
    // Note: Opacity fade is handled manually in update() to avoid
    // OpacityEffect compatibility issues with some Flame versions
    
    // Random rotation
    add(
      RotateEffect.by(
        pi * (0.5 + random.nextDouble()),
        EffectController(
          duration: SparkleEffect.effectDuration,
        ),
      ),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    // Manual opacity fade (ease-in curve)
    _elapsedTime += dt;
    final progress = (_elapsedTime / SparkleEffect.effectDuration).clamp(0.0, 1.0);
    
    // Ease-in: starts slow, accelerates
    final easedProgress = progress * progress;
    opacity = 1.0 - easedProgress;
  }
}

