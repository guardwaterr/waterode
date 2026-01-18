import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/foundation.dart' show protected;

import '../../water_guard_game.dart';
import '../pipe_segment.dart';

/// State of a hazard in the game.
enum HazardState {
  /// Hazard is active and needs to be fixed
  active,
  /// Hazard has been successfully fixed
  fixed,
}

/// Type of hazard for scoring, spawning, and drain logic.
/// 
/// Each hazard type has:
/// - A specific drain rate (% per second while active)
/// - Points awarded when fixed
/// - A unique fix gesture
/// 
/// The drain system creates meaningful gameplay:
/// - More hazards = faster tank drain
/// - Fixing hazards directly reduces drain rate
/// - Different hazard types have different urgency levels
enum HazardType {
  /// Pin-hole leak - fixed with tap
  /// Small but constant water loss
  leak(
    points: 50,
    drainRate: 0.8,  // 0.8% per second - small hole
    displayName: 'Leak',
  ),
  
  /// Stress crack - fixed with swipe
  /// Moderate water loss through crack
  crack(
    points: 75,
    drainRate: 1.2,  // 1.2% per second - larger opening
    displayName: 'Crack',
  ),
  
  /// Open valve - fixed with hold
  /// Major water loss - highest priority to fix
  valve(
    points: 100,
    drainRate: 2.0,  // 2.0% per second - wide open valve
    displayName: 'Valve',
  );

  /// Points awarded for fixing this hazard type
  final int points;
  
  /// Tank drain rate per second while this hazard is active (%)
  final double drainRate;
  
  /// Display name for UI
  final String displayName;

  const HazardType({
    required this.points,
    required this.drainRate,
    required this.displayName,
  });
}

/// Base class for all hazard types in the game.
/// 
/// Each hazard has:
/// - A visual representation (sprite or animation)
/// - A hitbox slightly larger than the visual (20% larger for forgiving gameplay)
/// - A state (active, fixed)
/// - A damage contribution rate while active (1% per second)
abstract class Hazard extends PositionComponent with HasGameReference<WaterGuardGame> {
  /// The type of this hazard
  final HazardType type;
  
  /// Current state of the hazard
  HazardState _state = HazardState.active;
  
  /// The pipe segment this hazard is attached to
  final PipeSegment pipeSegment;
  
  /// Offset position relative to the pipe segment
  final Vector2 offsetOnPipe;
  
  /// Callback when hazard is fixed
  void Function(Hazard hazard)? onFixed;
  
  /// Callback when hazard exits screen unfixed
  void Function(Hazard hazard)? onExitedUnfixed;
  
  /// Time since this hazard spawned (for quick-fix bonus detection)
  double timeSinceSpawn = 0.0;
  
  /// Quick fix threshold in seconds
  static const double quickFixThreshold = 2.0;
  
  /// Hitbox enlargement factor (20% larger for forgiving gameplay)
  static const double hitboxEnlargementFactor = 1.2;

  Hazard({
    required this.type,
    required this.pipeSegment,
    required this.offsetOnPipe,
    super.size,
  });

  /// Whether this hazard is currently active (not fixed)
  bool get isActive => _state == HazardState.active;

  /// Whether this hazard has been fixed
  bool get isFixed => _state == HazardState.fixed;

  /// Current state of the hazard
  HazardState get state => _state;

  /// Whether this hazard was fixed quickly (within quickFixThreshold seconds)
  bool get wasQuickFix => timeSinceSpawn <= quickFixThreshold;

  /// The drain rate per second while this hazard is active.
  /// Returns 0 when fixed - fixing a hazard stops its contribution to tank drain.
  double get drainRate => isActive ? type.drainRate : 0.0;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // Position relative to the pipe segment
    updatePosition();
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    if (isActive) {
      timeSinceSpawn += dt;
    }
    
    // Update position to follow the pipe segment
    // (can be overridden in subclasses, e.g., ValveHazard pauses during hold)
    updatePosition();
    
    // Check if hazard has exited the screen unfixed
    if (isActive && hasExitedLeft) {
      onExitedUnfixed?.call(this);
      removeFromParent();
      return;
    }
    
    // Remove fixed hazards after they exit the left side of the screen.
    // This prevents the bug where fixed hazards reappear when their
    // attached pipe segment gets recycled to the right side.
    if (isFixed && hasExitedLeft) {
      removeFromParent();
    }
  }
  
  /// Updates the hazard position relative to its pipe segment.
  /// 
  /// Override in subclasses to customize position behavior.
  /// For example, ValveHazard pauses position updates while being held.
  @protected
  void updatePosition() {
    position.x = pipeSegment.position.x + offsetOnPipe.x;
    position.y = pipeSegment.position.y + offsetOnPipe.y;
  }

  /// Checks if this hazard has completely exited the left side of the screen.
  bool get hasExitedLeft => position.x + size.x < 0;

  /// Checks if this hazard is visible on screen.
  bool get isVisible {
    return position.x < WaterGuardGame.gameWidth && position.x + size.x > 0;
  }

  /// Attempts to fix this hazard with the given input type.
  /// Returns true if the fix was successful.
  bool attemptFix(HazardInputType inputType) {
    if (!isActive) return false;
    
    if (canBeFixedWith(inputType)) {
      fix();
      return true;
    }
    return false;
  }

  /// Returns true if this hazard can be fixed with the given input type.
  bool canBeFixedWith(HazardInputType inputType);

  /// Fixes the hazard - called when the correct gesture is performed.
  void fix() {
    if (!isActive) return;
    
    _state = HazardState.fixed;
    onFixed?.call(this);
    onFixComplete();
  }

  /// Called when the hazard is successfully fixed.
  /// Override in subclasses to show fix animation/effect.
  void onFixComplete();

  /// Creates a hitbox for this hazard that is 20% larger than the visual.
  RectangleHitbox createEnlargedHitbox() {
    final enlargedSize = size * hitboxEnlargementFactor;
    final offset = (enlargedSize - size) / 2;
    
    return RectangleHitbox(
      size: enlargedSize,
      position: -offset,
      isSolid: false,
    );
  }
}

/// Input types for fixing hazards.
enum HazardInputType {
  /// Single tap
  tap,
  /// Swipe/drag gesture
  swipe,
  /// Long press/hold gesture
  hold,
}

