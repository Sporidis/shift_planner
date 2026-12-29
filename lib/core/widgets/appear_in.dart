import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/motion.dart';
import 'package:shift_planner/core/widgets/fade_rise.dart';

/// Fades [child] in and lets it rise a little, once, when it first shows:
/// the rows of a list coming in one after another.
///
/// Only the first time: a rebuild doesn't play it again, so rows don't wave
/// each time a shift is added. Give it a key that follows the row (e.g. the
/// person's id) so a row that is new gets its own entrance.
class AppearIn extends StatefulWidget {
  const new({required this.index, required this.child, super.key});

  /// The row's place in the list: each waits [AppMotion.stagger] longer
  /// than the one before it. From [lastStaggered] on they all come
  /// together, so a long list doesn't keep you waiting.
  final int index;
  final Widget child;

  static const lastStaggered = 10;

  /// When the row at [index] is fully in, from when the list first shows:
  /// for something in it that should move only after that, like a bar
  /// that grows.
  static Duration inAfter(int index) =>
      AppMotion.stagger * index.clamp(0, lastStaggered) + AppMotion.medium;

  @override
  State<AppearIn> createState() => _AppearInState();
}

class _AppearInState extends State<AppearIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);

  /// One controller for the wait and the entrance: the wait is the first
  /// part of it, so there is no timer to cancel.
  late final Animation<double> _entrance;

  bool _hasStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Here, not in initState: that may not read the MediaQuery yet.
    if (_hasStarted) return;
    _hasStarted = true;

    final total = AppearIn.inAfter(widget.index);
    final wait = total - AppMotion.medium;
    _entrance = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        wait.inMicroseconds / total.inMicroseconds,
        1,
        curve: AppMotion.curve,
      ),
    );

    if (context.reducesMotion) {
      _controller.value = 1;
    } else {
      _controller
        ..duration = total
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeRise(animation: _entrance, child: widget.child);
  }
}
