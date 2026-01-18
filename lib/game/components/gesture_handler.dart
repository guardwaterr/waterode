import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../controllers/hazard_spawner.dart';
import '../water_guard_game.dart';
import 'hazards/hazards.dart';

/// Handles player gestures for fixing hazards.
/// 
/// Gesture types:
/// - Tap: Single tap triggers fix for leaks
/// - Drag/Swipe: Swipe gesture triggers fix for cracks
/// - Long-press: Hold for 1 second triggers fix for valves
/// 
/// Each gesture only affects hazards within the touch area.
/// Shows visual feedback during gestures (especially for hold gesture).
/// 
/// This component receives events from the game level (WaterGuardGame)
/// which captures all touch inputs and forwards them here.
class GestureHandler extends Component with HasGameReference<WaterGuardGame> {
  /// Reference to hazard spawner
  late HazardSpawner _hazardSpawner;
  
  /// Minimum drag distance to register as a swipe (in pixels)
  static const double minSwipeDistance = 50.0;
  
  /// Currently active valve being held
  ValveHazard? _activeValve;
  
  /// Start position of current drag
  Vector2? _dragStartPosition;
  
  /// Hold progress indicator component
  HoldProgressIndicator? _progressIndicator;
  
  /// Callback when a hazard is fixed
  void Function(Hazard hazard)? onHazardFixed;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _hazardSpawner = game.hazardSpawner;
  }

  // ---------- TAP HANDLING ----------
  
  /// Called when a tap down event occurs.
  void handleTapDown(Vector2 worldPosition) {
    // Check for valve (start hold)
    final valve = _hazardSpawner.getValveAt(worldPosition);
    if (valve != null) {
      _startValveHold(valve, worldPosition);
    }
  }

  /// Called when a tap up event occurs.
  void handleTapUp(Vector2 worldPosition) {
    // If we were holding a valve, cancel it (tap up = not a long press)
    if (_activeValve != null) {
      _cancelValveHold();
    }
    
    // Try to fix a leak with tap
    final fixed = _hazardSpawner.attemptFixAt(worldPosition, HazardInputType.tap);
    if (fixed != null) {
      onHazardFixed?.call(fixed);
    }
  }

  /// Called when a tap is cancelled.
  void handleTapCancel() {
    _cancelValveHold();
  }

  // ---------- DRAG/SWIPE HANDLING ----------
  
  /// Called when a drag starts.
  void handleDragStart(Vector2 worldPosition) {
    _dragStartPosition = worldPosition;
    
    // Check if we're starting a drag on a valve (for hold gesture)
    final valve = _hazardSpawner.getValveAt(worldPosition);
    if (valve != null) {
      _startValveHold(valve, worldPosition);
    }
  }

  /// Called when a drag updates.
  void handleDragUpdate(Vector2 worldPosition) {
    // If we have an active valve, check if we're still over it
    if (_activeValve != null) {
      final valve = _hazardSpawner.getValveAt(worldPosition);
      if (valve != _activeValve) {
        // Dragged off the valve, cancel hold
        _cancelValveHold();
      } else {
        // Update progress indicator position
        _progressIndicator?.position = worldPosition;
      }
    }
  }

  /// Called when a drag ends.
  void handleDragEnd(Vector2 worldPosition) {
    // Cancel any active valve hold
    _cancelValveHold();
    
    if (_dragStartPosition != null) {
      // Calculate drag distance for swipe detection
      final dragDistance = (_dragStartPosition! - worldPosition).length;
      
      // If it's a significant swipe, try to fix cracks along the path
      if (dragDistance >= minSwipeDistance) {
        // Try to fix at both start and end positions
        var fixed = _hazardSpawner.attemptFixAt(
          _dragStartPosition!, 
          HazardInputType.swipe,
        );
        if (fixed != null) {
          onHazardFixed?.call(fixed);
        }
        
        fixed = _hazardSpawner.attemptFixAt(
          worldPosition, 
          HazardInputType.swipe,
        );
        if (fixed != null) {
          onHazardFixed?.call(fixed);
        }
        
        // Also check middle of the swipe
        final midPoint = (_dragStartPosition! + worldPosition) / 2;
        fixed = _hazardSpawner.attemptFixAt(midPoint, HazardInputType.swipe);
        if (fixed != null) {
          onHazardFixed?.call(fixed);
        }
      } else {
        // Short drag - treat it as a tap (fixes gesture arena conflict)
        // This handles cases where pan gesture wins over tap due to slight finger movement
        final fixed = _hazardSpawner.attemptFixAt(worldPosition, HazardInputType.tap);
        if (fixed != null) {
          onHazardFixed?.call(fixed);
        }
      }
      
      _dragStartPosition = null;
    }
  }

  /// Called when a drag is cancelled.
  void handleDragCancel() {
    _cancelValveHold();
    _dragStartPosition = null;
  }

  // ---------- VALVE HOLD HANDLING ----------
  
  void _startValveHold(ValveHazard valve, Vector2 position) {
    _activeValve = valve;
    valve.startHold();
    
    // Create progress indicator
    _progressIndicator = HoldProgressIndicator(
      valve: valve,
    )..position = position;
    
    game.world.add(_progressIndicator!);
  }

  void _cancelValveHold() {
    _activeValve?.cancelHold();
    _activeValve = null;
    
    _progressIndicator?.removeFromParent();
    _progressIndicator = null;
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    // Check if valve was fixed (through its own update)
    if (_activeValve != null && _activeValve!.isFixed) {
      onHazardFixed?.call(_activeValve!);
      _progressIndicator?.removeFromParent();
      _progressIndicator = null;
      _activeValve = null;
    }
  }
  
  /// Resets the gesture handler state.
  void reset() {
    _cancelValveHold();
    _dragStartPosition = null;
  }
}

/// Visual indicator for valve hold progress.
class HoldProgressIndicator extends PositionComponent {
  final ValveHazard valve;
  
  /// Size of the progress indicator
  static const double indicatorSize = 60.0;
  
  /// Stroke width of the progress arc
  static const double strokeWidth = 6.0;
  
  /// Background color
  static const Color backgroundColor = Color(0x66000000);
  
  /// Progress color
  static const Color progressColor = Color(0xFF27AE60);

  HoldProgressIndicator({required this.valve}) : super(
    size: Vector2.all(indicatorSize),
    anchor: Anchor.center,
  );

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    
    final center = Offset(size.x / 2, size.y / 2);
    final radius = indicatorSize / 2 - strokeWidth / 2;
    
    // Draw background circle
    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    
    canvas.drawCircle(center, radius, bgPaint);
    
    // Draw progress arc
    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    
    final progress = valve.holdProgress;
    final sweepAngle = progress * 2 * 3.14159;
    
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -3.14159 / 2, // Start from top
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    // Remove if valve is no longer being held or is fixed
    if (!valve.isBeingHeld || valve.isFixed) {
      removeFromParent();
    }
  }
}

