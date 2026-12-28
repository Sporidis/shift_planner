import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

void main() {
  Shift buildShift({
    required DateTime start,
    required DateTime end,
    String id = 's1',
  }) =>
      Shift(id: id, personId: 'p1', locationId: 'loc1', start: start, end: end);

  /// A shift on 7 Dec 2026 from [startHour] to [endHour].
  Shift shiftAt(int startHour, int endHour) => buildShift(
    start: DateTime(2026, 12, 7, startHour),
    end: DateTime(2026, 12, 7, endHour),
  );

  group('Shift.duration', () {
    test('is the time between start and end', () {
      expect(shiftAt(8, 12).duration, const Duration(hours: 4));
    });

    test('works for a shift that crosses midnight', () {
      final night = buildShift(
        start: DateTime(2026, 12, 7, 22),
        end: DateTime(2026, 12, 8, 6),
      );

      expect(night.duration, const Duration(hours: 8));
    });
  });

  group('Shift.day', () {
    test('is the day the shift starts, at midnight', () {
      expect(shiftAt(8, 12).day, DateTime(2026, 12, 7));
    });

    test('is the start day for a shift that crosses midnight', () {
      final night = buildShift(
        start: DateTime(2026, 12, 7, 22),
        end: DateTime(2026, 12, 8, 6),
      );

      expect(night.day, DateTime(2026, 12, 7));
    });
  });

  group('Shift.touches', () {
    final morning = shiftAt(7, 15);
    final afternoon = shiftAt(15, 18).copyWith(id: 's2');

    test('is true for a shift that starts where this one ends', () {
      expect(morning.touches(afternoon), isTrue);
    });

    test('is true for a shift that ends where this one starts', () {
      expect(afternoon.touches(morning), isTrue);
    });

    test('is false with a break in between', () {
      final laterAfternoon = shiftAt(16, 18).copyWith(id: 's2');

      expect(morning.touches(laterAfternoon), isFalse);
    });

    test('is false at another location or for another person', () {
      final elsewhere = afternoon.copyWith(locationId: 'loc2');
      final colleague = afternoon.copyWith(personId: 'p2');

      expect(morning.touches(elsewhere), isFalse);
      expect(morning.touches(colleague), isFalse);
    });

    test('is false for the shift itself', () {
      expect(morning.touches(morning), isFalse);
    });
  });

  group('Shift.overlaps', () {
    test('is true when one shift starts during the other', () {
      expect(shiftAt(8, 12).overlaps(shiftAt(10, 14)), isTrue);
    });

    test('is true when one shift is inside the other', () {
      expect(shiftAt(8, 16).overlaps(shiftAt(10, 12)), isTrue);
      expect(shiftAt(10, 12).overlaps(shiftAt(8, 16)), isTrue);
    });

    test('is true for identical times', () {
      expect(shiftAt(8, 12).overlaps(shiftAt(8, 12)), isTrue);
    });

    test('is false for touching shifts', () {
      expect(shiftAt(8, 12).overlaps(shiftAt(12, 16)), isFalse);
      expect(shiftAt(12, 16).overlaps(shiftAt(8, 12)), isFalse);
    });

    test('is false for separate shifts', () {
      expect(shiftAt(8, 10).overlaps(shiftAt(14, 16)), isFalse);
    });

    test('is the same in both directions', () {
      final a = shiftAt(8, 12);
      final b = shiftAt(11, 15);

      expect(a.overlaps(b), b.overlaps(a));
    });

    test('detects overlap across midnight', () {
      final night = buildShift(
        start: DateTime(2026, 12, 7, 22),
        end: DateTime(2026, 12, 8, 6),
      );
      final earlyMorning = buildShift(
        start: DateTime(2026, 12, 8, 4),
        end: DateTime(2026, 12, 8, 8),
      );

      expect(night.overlaps(earlyMorning), isTrue);
    });
  });

  group('Shift.copyWith', () {
    test('without arguments returns an equal shift', () {
      final shift = shiftAt(8, 12);

      expect(shift.copyWith(), shift);
    });

    test('replaces only the given fields', () {
      final copy = shiftAt(
        8,
        12,
      ).copyWith(personId: 'p2', end: DateTime(2026, 12, 7, 14));

      expect(copy.id, 's1');
      expect(copy.personId, 'p2');
      expect(copy.locationId, 'loc1');
      expect(copy.start, DateTime(2026, 12, 7, 8));
      expect(copy.end, DateTime(2026, 12, 7, 14));
    });
  });

  group('Shift equality', () {
    test('shifts with the same fields are equal and share a hashCode', () {
      final a = shiftAt(8, 12);
      final b = shiftAt(8, 12);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('shifts with a different field are not equal', () {
      final shift = shiftAt(8, 12);

      expect(shift, isNot(shift.copyWith(id: 's2')));
      expect(shift, isNot(shift.copyWith(personId: 'p2')));
      expect(shift, isNot(shift.copyWith(locationId: 'loc2')));
      expect(shift, isNot(shift.copyWith(start: DateTime(2026, 12, 7, 9))));
      expect(shift, isNot(shift.copyWith(end: DateTime(2026, 12, 7, 13))));
    });
  });

  test('toString shows id, person, location and times', () {
    expect(
      shiftAt(8, 12).toString(),
      'Shift(s1, p1 @ loc1, '
      '2026-12-07 08:00:00.000-2026-12-07 12:00:00.000)',
    );
  });
}
