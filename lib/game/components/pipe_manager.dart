import 'package:flame/components.dart';

import '../controllers/difficulty_controller.dart';
import '../water_guard_game.dart';
import 'pipe_segment.dart';

/// Manages the spawning and recycling of pipe segments.
/// 
/// The pipe scrolls continuously from right to left.
/// When a segment exits the left side of the screen, it is
/// repositioned to the right side (recycled) for memory efficiency.
class PipeManager extends Component with HasGameReference<WaterGuardGame> {
  final List<PipeSegment> _segments = [];
  late DifficultyController _difficultyController;
  
  /// Number of segments needed to cover the screen plus buffer
  int get _requiredSegments {
    if (PipeSegment.segmentWidth <= 0) return 5; // Default before first load
    
    // Calculate how many segments needed to cover screen width + 2 extra for seamless scrolling
    return (WaterGuardGame.gameWidth / PipeSegment.segmentWidth).ceil() + 2;
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // Get the difficulty controller from the game
    _difficultyController = game.difficultyController;
    
    // Create initial pipe segments
    await _initializeSegments();
  }
  
  /// Creates the initial set of pipe segments to cover the screen.
  Future<void> _initializeSegments() async {
    // First, add one segment to get the dimensions
    final firstSegment = PipeSegment();
    await add(firstSegment);
    _segments.add(firstSegment);
    
    // Position the first segment at the left edge
    firstSegment.setXPosition(0);
    
    // Now we know the segment width, create the rest
    final segmentsNeeded = _requiredSegments;
    
    for (var i = 1; i < segmentsNeeded; i++) {
      final segment = PipeSegment();
      await add(segment);
      _segments.add(segment);
      
      // Position each segment to the right of the previous one
      segment.setXPosition(i * PipeSegment.segmentWidth);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    final scrollSpeed = _difficultyController.pipeScrollSpeed;
    
    if (scrollSpeed <= 0) return; // Paused
    
    // Move all segments to the left
    for (final segment in _segments) {
      segment.position.x -= scrollSpeed * dt;
    }
    
    // Recycle segments that have exited the left side
    _recycleSegments();
  }
  
  /// Recycles segments that have completely exited the left side of the screen.
  void _recycleSegments() {
    // Find segments that need recycling
    for (final segment in _segments) {
      if (segment.hasExitedLeft) {
        // Find the rightmost segment
        final rightmostSegment = _getRightmostSegment();
        
        // Reposition this segment to the right of the rightmost one
        segment.repositionToRight(rightmostSegment);
      }
    }
  }
  
  /// Finds the segment furthest to the right.
  PipeSegment _getRightmostSegment() {
    return _segments.reduce((a, b) => a.position.x > b.position.x ? a : b);
  }
  
  /// Gets all visible pipe segments.
  List<PipeSegment> get visibleSegments {
    return _segments.where((s) => s.isVisible).toList();
  }
  
  /// Gets all pipe segments.
  List<PipeSegment> get allSegments => List.unmodifiable(_segments);
  
  /// Resets the pipe manager to its initial state.
  void reset() {
    // Reposition all segments to their initial positions
    for (var i = 0; i < _segments.length; i++) {
      _segments[i].setXPosition(i * PipeSegment.segmentWidth);
    }
  }
}

