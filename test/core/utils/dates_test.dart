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
      expect(mondayOf(DateTime(2027)), DateTime(2026, 12, 28));
    });

    test('stays at midnight in the week the clocks change', () {
      // Belgium switches to summer time on Sunday 28 March 2027.
      expect(mondayOf(DateTime(2027, 3, 28, 12)), DateTime(2027, 3, 22));
    });
  });
  group('isoWeekOf', () {
    test('matches the design: 14 Dec 2026 is week 51', () {
      expect(isoWeekOf(DateTime(2026, 12, 14)), 51);
    });

    test('gives 2026 a week 53, because the year starts on a Thursday', () {
      expect(isoWeekOf(DateTime(2026, 12, 28)), 53);
    });

    test('counts the last days of 2025 as week 1 of 2026', () {
      expect(isoWeekOf(DateTime(2025, 12, 29)), 1);
    });
  });

  group('weekRangeLabel', () {
    test('inside one month', () {
      expect(weekRangeLabel(DateTime(2026, 12, 14)), '14-20 December 2026');
    });

    test('across two months', () {
      expect(
        weekRangeLabel(DateTime(2026, 11, 30)),
        '30 November - 6 December 2026',
      );
    });

    test('across two years', () {
      expect(
        weekRangeLabel(DateTime(2026, 12, 28)),
        '28 December 2026 - 3 January 2027',
      );
    });
  });
  group('clockTime', () {
    test('always has two digits', () {
      expect(clockTime(DateTime(2026, 12, 14, 7, 5)), '07:05');
      expect(clockTime(DateTime(2026, 12, 14, 15)), '15:00');
    });
  });

  group('shortClockTime', () {
    test('drops the minutes on a whole hour', () {
      expect(shortClockTime(DateTime(2026, 12, 14, 7)), '07');
    });

    test('keeps them otherwise', () {
      expect(shortClockTime(DateTime(2026, 12, 14, 7, 30)), '07:30');
    });
  });

  group('clockTimeOf', () {
    test('writes a time of day with two digits each', () {
      expect(clockTimeOf(const Duration(hours: 7)), '07:00');
      expect(clockTimeOf(const Duration(hours: 13, minutes: 30)), '13:30');
    });
  });
}
