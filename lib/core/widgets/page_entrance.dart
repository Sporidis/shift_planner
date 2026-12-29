import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/motion.dart';
import 'package:shift_planner/core/widgets/fade_rise.dart';

/// Fades [child] in and lets it rise a little each time [page] changes:
/// switching between Schedule and Employees.
///
/// It keeps the same [child] and only plays again, so the pages keep their
/// state (scroll position, chosen tab) while they come in.
class PageEntrance extends StatefulWidget {
  const new({required this.page, required this.child, super.key});

  /// Which page shows, e.g. the tab's index.
  final Object page;
  final Widget child;

  @override
  State<PageEntrance> createState() => _PageEntranceState();
}

class _PageEntranceState extends State<PageEntrance>
    with SingleTickerProviderStateMixin {
  /// Starts at the end: the first page is just there, as is the rest of
  /// the screen around it.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    value: 1,
  );

  late final Animation<double> _entrance = CurvedAnimation(
    parent: _controller,
    curve: AppMotion.curve,
  );

  @override
  void didUpdateWidget(PageEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.page == oldWidget.page) return;

    _controller.duration = context.motion(AppMotion.medium);
    if (_controller.duration == Duration.zero) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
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
