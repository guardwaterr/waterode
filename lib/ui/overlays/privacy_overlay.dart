import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/game_panel.dart';
import '../../game/water_guard_game.dart';

/// Privacy Protocol overlay.
/// 
/// From the Implementation Plan (5.8 Privacy Protocol Screen):
/// - Simple scrollable text with privacy policy content
/// - "Close Document" button returns to Main Menu
class PrivacyOverlay extends StatefulWidget {
  final WaterGuardGame game;

  const PrivacyOverlay({
    super.key,
    required this.game,
  });

  @override
  State<PrivacyOverlay> createState() => _PrivacyOverlayState();
}

class _PrivacyOverlayState extends State<PrivacyOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  final ScrollController _scrollController = ScrollController();

  /// Privacy policy content from GDD
  static const String _privacyContent = '''
WATER GUARD PRIVACY PROTOCOL

Effective Date: January 2026

1. DATA COLLECTION
This application operates entirely offline. No personal data, location data, or device identifiers are collected, stored, or transmitted to third parties.

2. LOCAL STORAGE
Your game progress is saved locally on your device. This includes:
• High scores
• Unlocked content (sectors, endless mode)
• Sound and music preferences

This data never leaves your device.

3. ANALYTICS
Water Guard does not use any analytics services. We do not track how you use the app, your play sessions, or any other behavioral data.

4. ADVERTISEMENTS
This application does not display advertisements of any kind.

5. IN-APP PURCHASES
Water Guard does not contain any in-app purchases or microtransactions.

6. THIRD-PARTY SERVICES
This app does not integrate with any third-party services, social media platforms, or external APIs.

7. CHILDREN'S PRIVACY
Water Guard is designed to be safe for all ages. We do not collect any data from any user, including children.

8. CHANGES TO THIS POLICY
Any changes to this privacy policy will be reflected in app updates with clear notification.

9. CONTACT
For questions about this privacy policy, please contact us through the app store listing.

Thank you for playing Water Guard!
Save water. Save the City.
''';

  @override
  void initState() {
    super.initState();
    
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutBack,
      ),
    );
    
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
    
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _close() {
    _animationController.reverse().then((_) {
      widget.game.showOverlay(WaterGuardGame.mainMenuOverlay);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.overlayBackground,
      child: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Center(
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 700,
                  maxHeight: 600,
                ),
                child: AnimatedGamePanel(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      // Header
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.hydroBlue.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.description,
                              color: AppColors.hydroBlue,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'PRIVACY PROTOCOL',
                                  style: AppTextStyles.heading.copyWith(
                                    color: AppColors.hydroBlue,
                                    fontSize: 20,
                                    letterSpacing: 1,
                                  ),
                                ),
                                Text(
                                  'Official Documentation',
                                  style: AppTextStyles.subtitle.copyWith(
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 16),
                      
                      // Scrollable content
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.pureWhite,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.industrialSlate.withValues(alpha: 0.1),
                              width: 1,
                            ),
                          ),
                          child: Scrollbar(
                            controller: _scrollController,
                            thumbVisibility: true,
                            child: SingleChildScrollView(
                              controller: _scrollController,
                              padding: const EdgeInsets.only(right: 12),
                              child: SelectableText(
                                _privacyContent,
                                style: AppTextStyles.body.copyWith(
                                  color: AppColors.industrialSlate,
                                  fontSize: 14,
                                  height: 1.6,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 20),
                      
                      // Close button
                      SizedBox(
                        width: 220,
                        child: GameButton(
                          text: 'Close Document',
                          onPressed: _close,
                          style: GameButtonStyle.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

