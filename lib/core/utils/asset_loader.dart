import 'package:flame/cache.dart';
import 'package:flame/flame.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

/// Centralized asset loader utility that pre-loads all images and audio
/// during the splash screen to prevent lag during gameplay.
class AssetLoader {
  static final AssetLoader _instance = AssetLoader._internal();
  factory AssetLoader() => _instance;
  AssetLoader._internal();

  bool _isLoaded = false;
  bool get isLoaded => _isLoaded;

  /// Whether audio is available (may be disabled on web due to browser limitations)
  static bool audioAvailable = true;

  // Image asset paths
  static const List<String> _imageAssets = [
    // Backgrounds
    'bg_sky.png',
    'bg_city.png',
    'bg_foreground.png',
    
    // Pipe
    'pipe_segment.png',
    
    // Hazards
    'hazard_leak_1.png',
    'hazard_leak_2.png',
    'hazard_leak_3.png',
    'hazard_leak_4.png',
    'hazard_crack.png',
    'hazard_valve.png',
    
    // Fix overlays
    'fix_tape.png',
    'fix_weld.png',
    'fix_check.png',
    
    // Effects
    'particle_sparkle.png',
    
    // UI
    'logo.png',
    'icon_pause.png',
    'icon_star_filled.png',
    'icon_star_outline.png',
  ];

  // Audio asset paths
  static const List<String> _audioAssets = [
    'bgm_gameplay.mp3',
    'sfx_alarm.mp3',
    'sfx_button.mp3',
    'sfx_failure.mp3',
    'sfx_fix_tape.mp3',
    'sfx_fix_valve.mp3',
    'sfx_fix_weld.mp3',
    'sfx_victory.mp3',
  ];

  /// Pre-loads all game assets.
  /// Call this during the splash screen.
  /// Returns a stream of progress values from 0.0 to 1.0.
  Stream<double> loadAllAssets() async* {
    if (_isLoaded) {
      yield 1.0;
      return;
    }

    final totalAssets = _imageAssets.length + _audioAssets.length;
    int loadedAssets = 0;

    // Load images
    final images = Images();
    for (final imagePath in _imageAssets) {
      try {
        await images.load(imagePath);
      } catch (e) {
        // Log error but continue loading other assets
        // ignore: avoid_print
        print('Warning: Failed to load image: $imagePath - $e');
      }
      loadedAssets++;
      yield loadedAssets / totalAssets;
    }

    // Pre-cache the images in Flame's global cache
    Flame.images = images;

    // Configure audio cache prefix for proper path resolution
    // On web, the path needs to match how Flutter serves assets
    FlameAudio.audioCache.prefix = 'assets/audios/';

    // Load audio files
    // On web, audio loading can fail due to browser limitations
    // We handle this gracefully and disable audio if needed
    int audioFailures = 0;
    
    for (final audioPath in _audioAssets) {
      try {
        // On web, we need to handle potential format issues
        await FlameAudio.audioCache.load(audioPath);
      } catch (e) {
        audioFailures++;
        // Log error but continue loading other assets
        // ignore: avoid_print
        print('Warning: Failed to load audio: $audioPath - $e');
      }
      loadedAssets++;
      yield loadedAssets / totalAssets;
    }
    
    // If all audio failed to load (common on web), mark audio as unavailable
    if (audioFailures == _audioAssets.length) {
      audioAvailable = false;
      // ignore: avoid_print
      print('Audio disabled: All audio files failed to load (web limitation)');
    } else if (kIsWeb && audioFailures > 0) {
      // On web, even partial failures might cause issues
      // ignore: avoid_print
      print('Warning: Some audio files failed to load on web');
    }

    _isLoaded = true;
    yield 1.0;
  }

  /// Synchronous check if a specific image is loaded.
  bool isImageLoaded(String path) {
    try {
      Flame.images.fromCache(path);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Get a loaded image from cache.
  /// Throws if image is not loaded.
  Future<void> ensureLoaded() async {
    if (!_isLoaded) {
      await loadAllAssets().last;
    }
  }
}

