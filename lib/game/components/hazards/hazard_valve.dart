import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/flame.dart';
import 'package:flutter/animation.dart';

import 'hazard.dart';

/// Loose Valve hazard.
/// 
/// Visual: Valve sprite with shake/wobble animation (oscillating position)
/// Input: Hold/long-press for 1 second
/// Fix feedback: Valve stops shaking, checkmark icon appears briefly
class ValveHazard extends Hazard {
  /// Valve sprite component
  late SpriteComponent _valveSprite;
  
  /// Fix sprite (checkmark)
  late SpriteComponent _fixSprite;
  
  /// Size of the valve hazard
  static final Vector2 hazardSize = Vector2(80, 80);
  
  /// Required hold duration in seconds (reduced from 1.0 for better playability)
  static const double holdDuration = 0.5;
  
  /// Wobble parameters
  static const double wobbleAmplitude = 3.0;  // pixels
  static const double wobbleFrequency = 15.0; // Hz
  
  /// Time accumulator for wobble animation
  double _wobbleTime = 0.0;
  
  /// Current hold progress (0.0 to 1.0)
  double _holdProgress = 0.0;
  
  /// Whether the valve is currently being held
  bool _isBeingHeld = false;

  ValveHazard({
    required super.pipeSegment,
    required super.offsetOnPipe,
  }) : super(
    type: HazardType.valve,
    size: hazardSize,
  );

  /// Current hold progress (0.0 to 1.0)
  double get holdProgress => _holdProgress;
  
  /// Whether this valve is currently being held
  bool get isBeingHeld => _isBeingHeld;

  /// Override to pause position updates while being held.
  /// This makes valves easier to fix at higher scroll speeds by
  /// "locking" them in place during the hold gesture.
  @override
  void updatePosition() {
    if (_isBeingHeld) {
      // Don't update position while being held - valve stays in place
      // This makes it much easier to complete the hold gesture
      return;
    }
    super.updatePosition();
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // Load valve sprite
    final valveImage = Flame.images.fromCache('hazard_valve.png');
    _valveSprite = SpriteComponent(
      sprite: Sprite(valveImage),
      size: size,
      anchor: Anchor.center,
      position: size / 2,
    );
    await add(_valveSprite);
    
    // Pre-load fix sprite (hidden initially)
    final fixImage = Flame.images.fromCache('fix_check.png');
    _fixSprite = SpriteComponent(
      sprite: Sprite(fixImage),
      size: size * 0.6, // Smaller checkmark
      anchor: Anchor.center,
      position: size / 2,
    )..opacity = 0;
    await add(_fixSprite);
    
    // Add enlarged hitbox for hold detection
    await add(createEnlargedHitbox());
  }

  @override
  bool canBeFixedWith(HazardInputType inputType) {
    return inputType == HazardInputType.hold;
  }

  /// Starts the hold gesture.
  void startHold() {
    if (!isActive) return;
    _isBeingHeld = true;
  }

  /// Ends the hold gesture (without completing the fix if not held long enough).
  void cancelHold() {
    _isBeingHeld = false;
    _holdProgress = 0.0;
  }

  /// Track fix sprite fade animation
  bool _fixFadeAnimationPlaying = false;
  double _fixFadeAnimationTime = 0.0;
  static const double _fixVisibleDuration = 0.5; // Hold visible
  static const double _fixFadeDuration = 0.3;    // Fade out

  @override
  void onFixComplete() {
    _isBeingHeld = false;
    
    // Stop wobble - reset to center
    _valveSprite.position = size / 2;
    _valveSprite.angle = 0;
    
    // Show the checkmark with scale animation
    _fixSprite.opacity = 1;
    _fixSprite.scale = Vector2.zero();
    
    // Animate the checkmark appearing then fading
    _fixSprite.add(
      ScaleEffect.to(
        Vector2.all(1.0),
        EffectController(duration: 0.2, curve: Curves.easeOutBack),
      ),
    );
    
    // Start the manual fade animation
    _fixFadeAnimationPlaying = true;
    _fixFadeAnimationTime = 0.0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    if (isActive) {
      // Update wobble animation
      _wobbleTime += dt;
      
      // Apply wobble effect (oscillating position)
      final wobbleOffset = math.sin(_wobbleTime * wobbleFrequency * 2 * math.pi) * wobbleAmplitude;
      _valveSprite.position = size / 2 + Vector2(wobbleOffset, 0);
      
      // Also add slight rotation wobble for more pronounced effect
      _valveSprite.angle = math.sin(_wobbleTime * wobbleFrequency * 2 * math.pi) * 0.05;
      
      // Update hold progress if being held
      if (_isBeingHeld) {
        _holdProgress += dt / holdDuration;
        
        if (_holdProgress >= 1.0) {
          _holdProgress = 1.0;
          fix();
        }
      }
    }
    
    // Handle fix sprite fade animation (manual opacity control)
    if (_fixFadeAnimationPlaying) {
      _fixFadeAnimationTime += dt;
      
      if (_fixFadeAnimationTime < _fixVisibleDuration) {
        // Hold visible phase - keep at full opacity
        _fixSprite.opacity = 1.0;
      } else {
        // Fade out phase
        final fadeProgress = ((_fixFadeAnimationTime - _fixVisibleDuration) / _fixFadeDuration).clamp(0.0, 1.0);
        _fixSprite.opacity = 1.0 - fadeProgress;
        
        if (fadeProgress >= 1.0) {
          _fixFadeAnimationPlaying = false;
        }
      }
    }
  }
}

