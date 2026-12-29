import 'package:flutter/widgets.dart';
import 'package:shift_planner/core/theme/app_constants.dart';

/// [child] faded in and risen [AppMotion.rise] as [animation] goes from 0
/// to 1: how rows and pages come in.
class FadeRise extends StatelessWidget {
  const new({required this.animation, required this.child, super.key});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      // Still there for a screen reader while it fades in: its buttons
      // work from the first frame.
      alwaysIncludeSemantics: true,
      child: AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, AppMotion.rise * (1 - animation.value)),
          child: child,
        ),
      ),
    );
  }
}
