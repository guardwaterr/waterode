import 'package:flame/components.dart';
import 'package:flame/flame.dart';

import '../water_guard_game.dart';

/// A single pipe segment that scrolls from right to left.
/// 
/// Pipe segments are managed by PipeManager which handles
/// spawning and recycling to maintain memory efficiency.
class PipeSegment extends SpriteComponent with HasGameReference<WaterGuardGame> {
  /// The width of a pipe segment sprite
  static double? _segmentWidth;
  
  /// The height of a pipe segment sprite
  static double? _segmentHeight;
  
  /// Get the width of a pipe segment (cached after first load)
  static double get segmentWidth => _segmentWidth ?? 0;
  
  /// Get the height of a pipe segment (cached after first load)
  static double get segmentHeight => _segmentHeight ?? 0;
  
  /// Calculates the Y position for the pipe (centered in bottom 35% of screen)
  static double get pipeYPosition {
    // Pipe position: Vertically centered in the bottom 35% of screen height
    // Bottom 35% starts at 65% of screen height
    final bottom35Start = WaterGuardGame.gameHeight * 0.65;
    final bottom35Center = bottom35Start + (WaterGuardGame.gameHeight * 0.35 / 2);
    
    // Center the pipe vertically in this zone
    return bottom35Center - (segmentHeight / 2);
  }
  
  PipeSegment() : super();

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    final image = Flame.images.fromCache('pipe_segment.png');
    sprite = Sprite(image);
    
    // Cache the segment dimensions
    _segmentWidth ??= image.width.toDouble();
    _segmentHeight ??= image.height.toDouble();
    
    // Set the size based on the sprite
    size = Vector2(segmentWidth, segmentHeight);
    
    // Position at the pipe Y level
    position.y = pipeYPosition;
  }
  
  /// Checks if this segment has completely exited the left side of the screen.
  bool get hasExitedLeft => position.x + size.x < 0;
  
  /// Checks if this segment is visible on screen.
  bool get isVisible {
    return position.x < WaterGuardGame.gameWidth && position.x + size.x > 0;
  }
  
  /// Repositions this segment to the right side of the screen,
  /// aligned with the given reference segment.
  void repositionToRight(PipeSegment referenceSegment) {
    position.x = referenceSegment.position.x + referenceSegment.size.x;
  }
  
  /// Repositions this segment to a specific X position.
  void setXPosition(double x) {
    position.x = x;
  }
}

