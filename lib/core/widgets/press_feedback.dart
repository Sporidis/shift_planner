import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/motion.dart';

/// Makes something small you tap feel like it gives: a little bigger under
/// the pointer, squeezed while pressed, and springing back when let go.
/// For shift bars and other small things, not for whole rows or cards.
///
/// Only listens: the tap itself stays with the child's own InkWell or
/// button. With less motion, or when [enabled] is false, it stays still.
class PressFeedback extends StatefulWidget {
  const new({required this.child, this.enabled = true, super.key});

  /// Under the pointer.
  static const hoverScale = 1.04;

  /// While pressed.
  static const pressScale = 0.95;

  final Widget child;
  final bool enabled;

  @override
  State<PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<PressFeedback> {
  bool _isHovered = false;
  bool _isPressed = false;

  void _setHovered(bool isHovered) {
    if (isHovered != _isHovered) setState(() => _isHovered = isHovered);
  }

  void _setPressed(bool isPressed) {
    if (isPressed != _isPressed) setState(() => _isPressed = isPressed);
  }

  @override
  Widget build(BuildContext context) {
    final isActive = widget.enabled && !context.reducesMotion;
    final scale = !isActive
        ? 1.0
        : _isPressed
        ? PressFeedback.pressScale
        : _isHovered
        ? PressFeedback.hoverScale
        : 1.0;

    return MouseRegion(
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: Listener(
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: AnimatedScale(
          scale: scale,
          // Squeezing is quick and plain; letting go springs back.
          duration: _isPressed ? AppMotion.fast : AppMotion.slow,
          curve: _isPressed ? AppMotion.curve : AppMotion.spring,
          child: widget.child,
        ),
      ),
    );
  }
}
