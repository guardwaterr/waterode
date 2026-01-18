import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_panel.dart';
import '../../game/controllers/audio_controller.dart';
import '../../game/water_guard_game.dart';

/// Toolbox Popup overlay (Settings).
///
/// From the Implementation Plan (5.4 Toolbox Popup):
/// - Modal overlay on Main Menu
/// - Two toggle switches: Music On/Off, Sound Effects On/Off
/// - Settings saved immediately when changed
/// - Tap outside or close button dismisses popup
///
/// Phase 6 Integration:
/// - Toggles control the AudioController settings
/// - Changes take effect immediately
class SettingsOverlay extends StatefulWidget {
  final WaterGuardGame game;

  const SettingsOverlay({super.key, required this.game});

  @override
  State<SettingsOverlay> createState() => _SettingsOverlayState();
}

class _SettingsOverlayState extends State<SettingsOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  // Settings state
  bool _musicEnabled = true;
  bool _sfxEnabled = true;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );

    _animationController.forward();

    // Load settings from AudioController
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final musicEnabled = prefs.getBool('musicEnabled') ?? true;
    final sfxEnabled = prefs.getBool('sfxEnabled') ?? true;

    // Update AudioController with loaded settings
    AudioService().updateSettings(
      musicEnabled: musicEnabled,
      sfxEnabled: sfxEnabled,
    );

    setState(() {
      _musicEnabled = musicEnabled;
      _sfxEnabled = sfxEnabled;
    });
  }

  Future<void> _saveSettings() async {
    // Update AudioController with new settings
    AudioService().updateSettings(
      musicEnabled: _musicEnabled,
      sfxEnabled: _sfxEnabled,
    );

    // Persist to shared_preferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('musicEnabled', _musicEnabled);
    await prefs.setBool('sfxEnabled', _sfxEnabled);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _close() {
    // Play button sound on close
    AudioService().playButtonSound();

    _animationController.reverse().then((_) {
      widget.game.removeOverlay(WaterGuardGame.settingsOverlay);
    });
  }

  void _toggleMusic(bool value) {
    setState(() {
      _musicEnabled = value;
    });
    _saveSettings();

    // Play feedback sound if SFX is enabled
    if (_sfxEnabled) {
      AudioService().playButtonSound();
    }
  }

  void _toggleSfx(bool value) {
    // Play sound BEFORE disabling (so we hear it)
    if (!value && _sfxEnabled) {
      AudioService().playButtonSound();
    }

    setState(() {
      _sfxEnabled = value;
    });
    _saveSettings();

    // Play sound if we just enabled it
    if (value) {
      AudioService().playButtonSound();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _close,
      child: Container(
        color: AppColors.overlayBackground,
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Center(
              child: GestureDetector(
                onTap: () {}, // Prevent tap from closing when tapping the panel
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxHeight < 400 || constraints.maxWidth < 400;
                      final padding = isCompact ? 20.0 : 32.0;
                      
                      return ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 400),
                        child: AnimatedGamePanel(
                          padding: EdgeInsets.all(padding),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Header
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.build,
                                        color: AppColors.hydroBlue,
                                        size: isCompact ? 22 : 28,
                                      ),
                                      SizedBox(width: isCompact ? 8 : 12),
                                      Text(
                                        'TOOLBOX',
                                        style: AppTextStyles.heading.copyWith(
                                          color: AppColors.hydroBlue,
                                          fontSize: isCompact ? 18 : 24,
                                        ),
                                      ),
                                    ],
                                  ),
                                  // Close button
                                  Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: _close,
                                      borderRadius: BorderRadius.circular(isCompact ? 10 : 12),
                                      child: Container(
                                        width: isCompact ? 32 : 40,
                                        height: isCompact ? 32 : 40,
                                        decoration: BoxDecoration(
                                          color: AppColors.alertRed.withValues(
                                            alpha: 0.1,
                                          ),
                                          borderRadius: BorderRadius.circular(isCompact ? 10 : 12),
                                        ),
                                        child: Icon(
                                          Icons.close,
                                          color: AppColors.alertRed,
                                          size: isCompact ? 18 : 24,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              SizedBox(height: isCompact ? 20 : 32),

                              // Music toggle
                              _buildToggleRow(
                                icon: Icons.music_note,
                                label: 'Music',
                                value: _musicEnabled,
                                onChanged: _toggleMusic,
                                compact: isCompact,
                              ),

                              SizedBox(height: isCompact ? 10 : 16),

                              // SFX toggle
                              _buildToggleRow(
                                icon: Icons.volume_up,
                                label: 'Sound Effects',
                                value: _sfxEnabled,
                                onChanged: _toggleSfx,
                                compact: isCompact,
                              ),

                              SizedBox(height: isCompact ? 16 : 24),

                              // Version info
                              Text(
                                'Water Guard v1.0.0',
                                style: AppTextStyles.subtitle.copyWith(
                                  color: AppColors.disabledGrey,
                                  fontSize: isCompact ? 11 : 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToggleRow({
    required IconData icon,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool compact = false,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16, 
        vertical: compact ? 8 : 12,
      ),
      decoration: BoxDecoration(
        color: AppColors.industrialSlate.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(compact ? 10 : 12),
        border: Border.all(
          color: AppColors.industrialSlate.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: value ? AppColors.hydroBlue : AppColors.disabledGrey,
            size: compact ? 20 : 24,
          ),
          SizedBox(width: compact ? 8 : 12),
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.body.copyWith(
                color: value
                    ? AppColors.industrialSlate
                    : AppColors.disabledGrey,
                fontSize: compact ? 13 : 16,
              ),
            ),
          ),
          Transform.scale(
            scale: compact ? 0.85 : 1.0,
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: AppColors.hydroBlue,
              activeTrackColor: AppColors.hydroBlue.withValues(alpha: 0.4),
              inactiveThumbColor: AppColors.disabledGrey,
              inactiveTrackColor: AppColors.disabledGrey.withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }
}
