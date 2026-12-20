import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/features/schedule/presentation/timeline_axis.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_bar.dart';

/// One person on one day of the timeline: their shifts placed by the hour
/// on the 03:00–22:00 axis, an absence, or a + to add a shift.
///
/// Fills the width its parent gives it; the line beside it comes from the
/// grid.
class DayCell extends StatelessWidget {
  const new({
    required this.day,
    this.shifts = const [],
    this.absenceLabel,
    this.onAdd,
    this.addLabel = 'Add a shift',
    super.key,
  });

  /// The same height as a PersonCell, so a row lines up.
  static const height = 48.0;

  /// Narrower than this, a bar's times can't be read.
  static const minBarWidth = 44.0;

  /// Midnight of the day this cell shows.
  final DateTime day;

  /// Each bar is placed by its own start and end.
  final List<ShiftBar> shifts;

  /// E.g. "Exam" or "Leave": hatches the day behind any shifts.
  final String? absenceLabel;

  /// Shows a + on a free day. `null`: nothing can be added here.
  final VoidCallback? onAdd;

  /// What a screen reader says for the +, e.g. "Add shift for Tom on
  /// Tuesday".
  final String addLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final absenceLabel = this.absenceLabel;
    final onAdd = this.onAdd;
    final isFree = shifts.isEmpty && absenceLabel == null;

    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;

          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _HourLines(scheme.outlineVariant),
                ),
              ),
              if (absenceLabel != null)
                Positioned.fill(
                  top: AppSpace.s2,
                  bottom: AppSpace.s2,
                  left: AppSpace.s1,
                  right: AppSpace.s1,
                  child: _Absence(label: absenceLabel),
                ),
              for (final bar in shifts) _place(bar, width),
              if (isFree && onAdd != null)
                Positioned.fill(
                  top: AppSpace.s3,
                  bottom: AppSpace.s3,
                  left: AppSpace.s1,
                  right: AppSpace.s1,
                  child: _AddButton(onTap: onAdd, label: addLabel),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Puts [bar] where its hours are, at least [minBarWidth] wide and always
  /// inside the cell.
  Positioned _place(ShiftBar bar, double width) {
    double at(DateTime time) =>
        TimelineAxis.fraction(time.difference(day)).clamp(0.0, 1.0);

    final barWidth = math.min(
      math.max((at(bar.end) - at(bar.start)) * width, minBarWidth),
      width,
    );
    // A late shift slides left rather than past the cell's edge.
    final left = math.min(at(bar.start) * width, width - barWidth);

    return Positioned(
      left: left,
      width: barWidth,
      top: AppSpace.s3,
      height: 24,
      child: bar,
    );
  }
}

/// The faint lines at 06, 12 and 18 that the day header's ticks label.
class _HourLines extends CustomPainter {
  const new(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (final hour in TimelineAxis.tickHours) {
      // On a whole pixel plus a half, so the 1 px line stays sharp.
      final x =
          (size.width * TimelineAxis.fraction(Duration(hours: hour)))
              .floorToDouble() +
          0.5;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_HourLines oldDelegate) => oldDelegate.color != color;
}

/// A hatched block with the reason in the middle, e.g. "Exam".
class _Absence extends StatelessWidget {
  const new({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: CustomPaint(
        painter: _Hatch(scheme.outline),
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s1),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Thin diagonal stripes, 6 px apart.
class _Hatch extends CustomPainter {
  const new(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    // Start one height to the left, so the stripes also cover the corner.
    for (var x = -size.height; x < size.width; x += 6) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Hatch oldDelegate) => oldDelegate.color != color;
}

/// The + on a free day: shows on hover or keyboard focus, and can always be
/// tapped.
class _AddButton extends StatefulWidget {
  const new({required this.onTap, required this.label});

  final VoidCallback onTap;
  final String label;

  @override
  State<_AddButton> createState() => _AddButtonState();
}

class _AddButtonState extends State<_AddButton> {
  var _hovered = false;
  var _focused = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AppRadius.sm);

    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: widget.onTap,
        onHover: (hovered) => setState(() => _hovered = hovered),
        onFocusChange: (focused) => setState(() => _focused = focused),
        borderRadius: radius,
        child: AnimatedOpacity(
          opacity: _hovered || _focused ? 1 : 0,
          duration: AppMotion.fast,
          curve: AppMotion.curve,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: scheme.outline),
              borderRadius: radius,
            ),
            child: Center(
              child: Icon(
                Icons.add,
                size: 16,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
