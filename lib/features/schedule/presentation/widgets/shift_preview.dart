import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/timeline_axis.dart';

/// A thin track of the 03:00–22:00 day with the shift on it, so the times
/// picked in the shift dialog can be seen at a glance. Slides along as the
/// times change.
///
/// Fills the width its parent gives it.
class ShiftPreview extends StatelessWidget {
  const new({
    required this.day,
    required this.start,
    required this.end,
    required this.color,
    this.isBlocked = false,
    super.key,
  });

  /// Midnight of the day the shift starts.
  final DateTime day;
  final DateTime start;
  final DateTime end;

  /// The color of the shift's location.
  final LocationColor color;

  /// A blocking rule is broken: the shift turns the error color.
  final bool isBlocked;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final span = TimelineAxis.spanOf(day, start, end);
    // No sliding for people who turned animations off.
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.medium;

    // For the eye only: the dialog says the times in words next to it.
    return ExcludeSemantics(
      child: SizedBox(
        height: 14,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: ColoredBox(
            color: scheme.surfaceContainerHighest,
            child: LayoutBuilder(
              builder: (context, constraints) => Stack(
                children: [
                  AnimatedPositioned(
                    duration: duration,
                    curve: AppMotion.curve,
                    top: 2,
                    bottom: 2,
                    left: span.start * constraints.maxWidth,
                    width: (span.end - span.start) * constraints.maxWidth,
                    child: AnimatedContainer(
                      duration: duration,
                      curve: AppMotion.curve,
                      decoration: BoxDecoration(
                        color: isBlocked
                            ? scheme.error
                            : AppTokens.of(context).location(color).dot,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
