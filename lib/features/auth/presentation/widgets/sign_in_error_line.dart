import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/motion.dart';

/// The error with a red dot. A new failed try gives it a new [shakeKey],
/// and it shakes: the same words would otherwise look like nothing
/// happened.
class SignInErrorLine extends StatefulWidget {
  const new(this.message, {required this.shakeKey, super.key});

  final String message;
  final int shakeKey;

  @override
  State<SignInErrorLine> createState() => _SignInErrorLineState();
}

class _SignInErrorLineState extends State<SignInErrorLine>
    with SingleTickerProviderStateMixin {
  late final _shake = AnimationController(
    vsync: this,
    duration: AppMotion.slow,
  );

  /// Whether the first shake was started. It waits for
  /// didChangeDependencies: initState may not read the MediaQuery yet.
  bool _hasShaken = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasShaken) return;
    _hasShaken = true;
    _startShake();
  }

  @override
  void didUpdateWidget(SignInErrorLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shakeKey != widget.shakeKey) _startShake();
  }

  void _startShake() {
    // With less motion asked for, the words change and that is all.
    if (context.reducesMotion) return;
    _shake.forward(from: 0);
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;

    return AnimatedBuilder(
      animation: _shake,
      // Two swings to each side, 4 wide, settling as it ends.
      builder: (context, child) => Transform.translate(
        offset: Offset(
          4 * math.sin(_shake.value * 4 * math.pi) * (1 - _shake.value),
          0,
        ),
        child: child,
      ),
      child: Semantics(
        liveRegion: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s2,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: error, shape: BoxShape.circle),
              ),
            ),
            Expanded(
              child: Text(
                widget.message,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: error, height: 1.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
