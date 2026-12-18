import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/utils/dates.dart';

void main() {
  group('mondayOf', () {
    test('returns a Monday itself, at midnight', () {
      expect(mondayOf(DateTime(2026, 12, 14, 15, 30)), DateTime(2026, 12, 14));
    });

    test('goes back to the Monday from a Sunday', () {
      expect(mondayOf(DateTime(2026, 12, 20)), DateTime(2026, 12, 14));
    });

    test('crosses into the previous month and year', () {
      expect(mondayOf(DateTime(2027, 1, 1)), DateTime(2026, 12, 28));
    });

    test('stays at midnight in the week the clocks change', () {
      // Belgium switches to summer time on Sunday 28 March 2027.
      expect(mondayOf(DateTime(2027, 3, 28, 12)), DateTime(2027, 3, 22));
    });
  });
}
