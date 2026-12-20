import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/schedule/presentation/timeline_axis.dart';

void main() {
  group('TimelineAxis.fraction', () {
    test('is 0 at the start, 03:00', () {
      expect(TimelineAxis.fraction(const Duration(hours: 3)), 0);
    });

    test('is 1 at the end, 22:00', () {
      expect(TimelineAxis.fraction(const Duration(hours: 22)), 1);
    });

    test('puts 06:00 at 3 of 19 hours, as in the design', () {
      // Never compare doubles exactly: 3 / 19 is not exact in binary.
      expect(
        TimelineAxis.fraction(const Duration(hours: 6)),
        closeTo(0.158, 0.001),
      );
    });

    test('counts minutes too', () {
      expect(
        TimelineAxis.fraction(const Duration(hours: 12, minutes: 30)),
        closeTo(9.5 / 19, 0.0001),
      );
    });
  });
}
