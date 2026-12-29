import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/motion.dart';

/// What a page shows while its data comes, one at a time: the skeleton,
/// then the content, or an error. Fades from one to the next.
///
/// [state] says which one it is: the same state keeps its widget (and the
/// scroll position in it); a new one fades in over the old.
class ContentSwitcher extends StatelessWidget {
  const new({required this.state, required this.child, super.key});

  /// E.g. "loading", "loaded" or "error".
  final Object state;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: context.motion(AppMotion.medium),
      switchInCurve: AppMotion.curve,
      switchOutCurve: AppMotion.curve,
      // Each fills the page, old and new on top of each other.
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.expand, children: [...previous, ?current]),
      child: KeyedSubtree(key: ValueKey(state), child: child),
    );
  }
}
