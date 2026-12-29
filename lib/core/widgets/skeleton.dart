import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/motion.dart';

/// A grey block where text, an avatar or a bar will be, while the page
/// loads. Shaped like what comes, so nothing jumps when it arrives.
class SkeletonBlock extends StatelessWidget {
  const new({
    this.width,
    this.height = 10,
    this.radius = AppRadius.sm,
    super.key,
  });

  /// A round one, for an avatar.
  const new circle({required double size, Key? key})
    : this(width: size, height: size, radius: size / 2, key: key);

  /// `null`: as wide as there is room.
  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// A soft light that sweeps over [child]'s grey blocks, again and again,
/// to say the page is busy. Still with less motion. A screen reader hears
/// "Loading" instead of the blocks.
class Shimmer extends StatefulWidget {
  const new({required this.child, super.key});

  /// One sweep. Not a motion token: it loops, and slower reads calmer.
  static const sweep = Duration(milliseconds: 1400);

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Shimmer.sweep,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Stopped with less motion, so the blocks are simply grey.
    if (context.reducesMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final blocks = ExcludeSemantics(child: widget.child);

    return Semantics(
      label: 'Loading',
      container: true,
      child: context.reducesMotion
          ? blocks
          : AnimatedBuilder(
              animation: _controller,
              child: blocks,
              builder: (context, child) {
                // A band of light, from beyond the left edge to beyond the
                // right one.
                final center = -2 + 4 * _controller.value;
                return ShaderMask(
                  blendMode: BlendMode.srcATop,
                  shaderCallback: (bounds) => LinearGradient(
                    begin: Alignment(center - 1, 0),
                    end: Alignment(center + 1, 0),
                    colors: [
                      colors.surfaceContainerHighest,
                      colors.surfaceContainerLow,
                      colors.surfaceContainerHighest,
                    ],
                  ).createShader(bounds),
                  child: child,
                );
              },
            ),
    );
  }
}
