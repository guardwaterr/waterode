import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A reusable panel/container component following the Design Language.
/// 
/// Visual Properties:
/// - Shape: Rounded rectangles with 24dp corner radius
/// - Fill: Pipeline Grey or White at 95% opacity
/// - Border: 4dp solid border in Industrial Slate
/// - Shadow: Hard drop shadow (6dp offset, 0 blur, black at 20% opacity)
class GamePanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final bool showShadow;
  final double? width;
  final double? height;

  const GamePanel({
    super.key,
    required this.child,
    this.padding,
    this.backgroundColor,
    this.showShadow = true,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      padding: padding ?? const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.pipelineGrey.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.industrialSlate,
          width: 4,
        ),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  offset: const Offset(6, 6),
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}

/// An animated panel that enters with scale and bounce effect.
/// 
/// Entry animation: Scale from 0% to 110% (overshoot), then settle to 100%
/// Exit animation: Scale to 0% and fade out simultaneously
/// Animation curve: Ease-out-back (bouncy feel)
class AnimatedGamePanel extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final bool showShadow;
  final double? width;
  final double? height;
  final bool visible;
  final VoidCallback? onDismissed;

  const AnimatedGamePanel({
    super.key,
    required this.child,
    this.padding,
    this.backgroundColor,
    this.showShadow = true,
    this.width,
    this.height,
    this.visible = true,
    this.onDismissed,
  });

  @override
  State<AnimatedGamePanel> createState() => _AnimatedGamePanelState();
}

class _AnimatedGamePanelState extends State<AnimatedGamePanel>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
      ),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOut,
      ),
    );

    if (widget.visible) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(AnimatedGamePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible != oldWidget.visible) {
      if (widget.visible) {
        _controller.forward();
      } else {
        _controller.reverse().then((_) {
          widget.onDismissed?.call();
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _opacityAnimation.value,
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: GamePanel(
              padding: widget.padding,
              backgroundColor: widget.backgroundColor,
              showShadow: widget.showShadow,
              width: widget.width,
              height: widget.height,
              child: widget.child,
            ),
          ),
        );
      },
    );
  }
}

