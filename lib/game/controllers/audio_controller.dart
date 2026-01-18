import 'package:flame/components.dart';
import 'package:flame_audio/flame_audio.dart';

import '../../core/utils/asset_loader.dart';
import '../components/hazards/hazard.dart';

/// Manages all audio playback for Water Guard.
/// 
/// From the Implementation Plan (Phase 6: Audio Integration):
/// 
/// ### 6.1 Background Music
/// - Load the single BGM track
/// - Loop seamlessly during gameplay
/// - Lower volume when game is paused
/// - Respect the music toggle setting
/// 
/// ### 6.2 Sound Effects
/// - Tap fix (squish/thwack sound)
/// - Swipe fix (welding zap sound)
/// - Hold fix (ratchet click sound)
/// - Low health alarm (warning beep — starts when below 30%)
/// - Sector complete (victory jingle)
/// - Game over (failure sound)
/// - Button press (subtle click)
class AudioController extends Component {
  // Audio file paths
  static const String _bgmGameplay = 'bgm_gameplay.mp3';
  static const String _sfxAlarm = 'sfx_alarm.mp3';
  static const String _sfxButton = 'sfx_button.mp3';
  static const String _sfxFailure = 'sfx_failure.mp3';
  static const String _sfxFixTape = 'sfx_fix_tape.mp3';
  static const String _sfxFixValve = 'sfx_fix_valve.mp3';
  static const String _sfxFixWeld = 'sfx_fix_weld.mp3';
  static const String _sfxVictory = 'sfx_victory.mp3';

  // Volume levels
  static const double _normalBgmVolume = 0.5;
  static const double _pausedBgmVolume = 0.2;
  static const double _sfxVolume = 0.7;

  // Audio player references
  AudioPlayer? _bgmPlayer;
  AudioPlayer? _alarmPlayer;

  // Settings state
  bool _musicEnabled = true;
  bool _sfxEnabled = true;

  // State tracking
  bool _isPlayingBgm = false;
  bool _isPlayingAlarm = false;
  bool _isPaused = false;

  /// Whether music is currently enabled
  bool get musicEnabled => _musicEnabled;

  /// Whether sound effects are currently enabled
  bool get sfxEnabled => _sfxEnabled;

  /// Whether BGM is currently playing
  bool get isPlayingBgm => _isPlayingBgm;

  /// Whether the alarm is currently playing
  bool get isPlayingAlarm => _isPlayingAlarm;

  /// Sets whether music is enabled.
  /// Stops/starts BGM accordingly.
  set musicEnabled(bool value) {
    _musicEnabled = value;
    if (!value) {
      stopBgm();
    }
  }

  /// Sets whether sound effects are enabled.
  /// Stops alarm if playing and SFX is disabled.
  set sfxEnabled(bool value) {
    _sfxEnabled = value;
    if (!value) {
      stopAlarm();
    }
  }

  /// Updates settings from external source (e.g., settings overlay).
  void updateSettings({required bool musicEnabled, required bool sfxEnabled}) {
    this.musicEnabled = musicEnabled;
    this.sfxEnabled = sfxEnabled;
  }

  // ---------- BACKGROUND MUSIC ----------

  /// Starts playing the background music on loop.
  Future<void> startBgm() async {
    if (!_musicEnabled || _isPlayingBgm || !AssetLoader.audioAvailable) return;

    try {
      _bgmPlayer = await FlameAudio.loopLongAudio(
        _bgmGameplay,
        volume: _isPaused ? _pausedBgmVolume : _normalBgmVolume,
      );
      _isPlayingBgm = true;
    } catch (e) {
      // Silently fail - audio is not critical
      _isPlayingBgm = false;
    }
  }

  /// Stops the background music.
  void stopBgm() {
    _bgmPlayer?.stop();
    _bgmPlayer = null;
    _isPlayingBgm = false;
  }

  /// Pauses the background music (lowers volume).
  void pauseBgm() {
    _isPaused = true;
    _bgmPlayer?.setVolume(_pausedBgmVolume);
  }

  /// Resumes the background music (restores volume).
  void resumeBgm() {
    _isPaused = false;
    _bgmPlayer?.setVolume(_normalBgmVolume);
  }

  // ---------- SOUND EFFECTS ----------

  /// Plays a sound effect if SFX is enabled.
  Future<void> _playSfx(String filename) async {
    if (!_sfxEnabled || !AssetLoader.audioAvailable) return;

    try {
      await FlameAudio.play(filename, volume: _sfxVolume);
    } catch (e) {
      // Silently fail - audio is not critical
    }
  }

  /// Plays the button press sound effect.
  Future<void> playButtonSound() async {
    await _playSfx(_sfxButton);
  }

  /// Plays the appropriate fix sound based on hazard type.
  Future<void> playFixSound(HazardType type) async {
    switch (type) {
      case HazardType.leak:
        await _playSfx(_sfxFixTape);
      case HazardType.crack:
        await _playSfx(_sfxFixWeld);
      case HazardType.valve:
        await _playSfx(_sfxFixValve);
    }
  }

  /// Plays the sector complete (victory) sound.
  Future<void> playVictorySound() async {
    await _playSfx(_sfxVictory);
  }

  /// Plays the game over (failure) sound.
  Future<void> playFailureSound() async {
    await _playSfx(_sfxFailure);
  }

  // ---------- LOW HEALTH ALARM ----------

  /// Starts the low health alarm loop.
  Future<void> startAlarm() async {
    if (!_sfxEnabled || _isPlayingAlarm || !AssetLoader.audioAvailable) return;

    try {
      _alarmPlayer = await FlameAudio.loopLongAudio(
        _sfxAlarm,
        volume: _sfxVolume * 0.8, // Slightly lower to not be overwhelming
      );
      _isPlayingAlarm = true;
    } catch (e) {
      _isPlayingAlarm = false;
    }
  }

  /// Stops the low health alarm.
  void stopAlarm() {
    _alarmPlayer?.stop();
    _alarmPlayer = null;
    _isPlayingAlarm = false;
  }

  // ---------- LIFECYCLE ----------

  /// Called when gameplay starts - starts BGM.
  void onGameStart() {
    startBgm();
  }

  /// Called when gameplay ends - stops all audio.
  void onGameEnd() {
    stopBgm();
    stopAlarm();
  }

  /// Called when game is paused - lowers BGM volume.
  void onGamePause() {
    pauseBgm();
    stopAlarm(); // Stop alarm during pause
  }

  /// Called when game is resumed - restores BGM volume.
  void onGameResume() {
    resumeBgm();
  }

  /// Called when health enters low state (below 30%).
  void onLowHealth() {
    startAlarm();
  }

  /// Called when health exits low state (above 30%).
  void onHealthRestored() {
    stopAlarm();
  }

  /// Called when sector is completed successfully.
  void onSectorComplete() {
    stopAlarm();
    playVictorySound();
  }

  /// Called when game is over.
  void onGameOver() {
    stopAlarm();
    playFailureSound();
  }

  @override
  void onRemove() {
    stopBgm();
    stopAlarm();
    super.onRemove();
  }
}

/// Global audio controller instance for use from Flutter widgets.
/// This allows widgets like GameButton to play sounds without needing
/// a reference to the game.
class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  AudioController? _controller;

  /// Sets the audio controller reference.
  void setController(AudioController controller) {
    _controller = controller;
  }

  /// Gets the audio controller.
  AudioController? get controller => _controller;

  /// Whether music is enabled.
  bool get musicEnabled => _controller?.musicEnabled ?? true;

  /// Whether SFX is enabled.
  bool get sfxEnabled => _controller?.sfxEnabled ?? true;

  /// Updates settings.
  void updateSettings({required bool musicEnabled, required bool sfxEnabled}) {
    _controller?.updateSettings(
      musicEnabled: musicEnabled,
      sfxEnabled: sfxEnabled,
    );
  }

  /// Plays button sound - can be called from any widget.
  Future<void> playButtonSound() async {
    await _controller?.playButtonSound();
  }
}

