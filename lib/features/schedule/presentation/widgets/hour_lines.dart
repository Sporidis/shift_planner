import 'package:flutter/rendering.dart';
import 'package:shift_planner/features/schedule/presentation/timeline_axis.dart';

/// The faint lines at 06, 12 and 18 on the day's axis: in the timeline's
/// day cells and the shift dialog's day strip.
class HourLines extends CustomPainter {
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
  bool shouldRepaint(HourLines oldDelegate) => oldDelegate.color != color;
}
