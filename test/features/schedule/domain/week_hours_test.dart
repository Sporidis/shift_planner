import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/week_hours.dart';

/// A shift of [personId] on [day] December 2026, [from] to [to] o'clock.
Shift _shift(String personId, int day, int from, int to) => Shift(
  id: '$personId-$day-$from',
  personId: personId,
  locationId: 'gent',
  start: DateTime(2026, 12, day, from),
  end: DateTime(2026, 12, day, to),
);

void main() {
  // The week of Monday 14 December 2026.
  final monday = DateTime(2026, 12, 14);

  group('shiftsStartingInWeek', () {
    test('keeps Monday morning up to Sunday night', () {
      final shifts = [
        _shift('tom', 13, 7, 15), // the Sunday before
        _shift('tom', 14, 0, 8), // Monday at midnight
        _shift('tom', 20, 22, 23), // Sunday night
        _shift('tom', 21, 0, 8), // the Monday after
      ];

      expect(shiftsStartingInWeek(shifts, monday).map((shift) => shift.id), [
        'tom-14-0',
        'tom-20-22',
      ]);
    });
  });

  group('hoursByPerson', () {
    test('adds up each person apart', () {
      final hours = hoursByPerson([
        _shift('tom', 15, 7, 15),
        _shift('tom', 16, 7, 11),
        _shift('lien', 16, 14, 18),
      ]);

      expect(hours, {'tom': 12.0, 'lien': 4.0});
    });

    test('counts half hours', () {
      final hours = hoursByPerson([
        Shift(
          id: 's',
          personId: 'tom',
          locationId: 'gent',
          start: DateTime(2026, 12, 15, 7),
          end: DateTime(2026, 12, 15, 9, 30),
        ),
      ]);

      expect(hours['tom'], 2.5);
    });

    test('leaves out who works none', () {
      expect(hoursByPerson(const []), isEmpty);
    });
  });
}
