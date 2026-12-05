import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/locations/domain/entities/opening_hours.dart';

void main() {
  const hours = OpeningHours(
    locationId: 'loc1',
    weekday: DateTime.monday,
    opensAt: Duration(hours: 7),
    closesAt: Duration(hours: 18, minutes: 30),
  );

  group('OpeningHours.copyWith', () {
    test('without arguments returns equal opening hours', () {
      expect(hours.copyWith(), hours);
    });

    test('replaces only the given fields', () {
      final copy = hours.copyWith(
        weekday: DateTime.sunday,
        closesAt: const Duration(hours: 12),
      );

      expect(copy.locationId, 'loc1');
      expect(copy.weekday, DateTime.sunday);
      expect(copy.opensAt, const Duration(hours: 7));
      expect(copy.closesAt, const Duration(hours: 12));
    });
  });

  group('OpeningHours equality', () {
    test(
      'opening hours with the same fields are equal and share a hashCode',
      () {
        const other = OpeningHours(
          locationId: 'loc1',
          weekday: 1,
          opensAt: Duration(minutes: 420),
          closesAt: Duration(minutes: 1110),
        );

        expect(other, hours);
        expect(other.hashCode, hours.hashCode);
      },
    );

    test('opening hours with a different field are not equal', () {
      expect(hours, isNot(hours.copyWith(locationId: 'loc2')));
      expect(hours, isNot(hours.copyWith(weekday: DateTime.tuesday)));
      expect(hours, isNot(hours.copyWith(opensAt: const Duration(hours: 8))));
      expect(hours, isNot(hours.copyWith(closesAt: const Duration(hours: 19))));
    });
  });

  test('toString lists all fields', () {
    expect(
      hours.toString(),
      'OpeningHours(locationId: loc1, weekday: 1, '
      'opensAt: 7:00:00.000000, closesAt: 18:30:00.000000)',
    );
  });

  group('OpeningHours weekday', () {
    test('accepts Monday through Sunday', () {
      for (
        var weekday = DateTime.monday;
        weekday <= DateTime.sunday;
        weekday++
      ) {
        expect(hours.copyWith(weekday: weekday).weekday, weekday);
      }
    });

    test('rejects a weekday outside 1 to 7', () {
      for (final weekday in [0, 8]) {
        expect(
          () => OpeningHours(
            locationId: 'loc1',
            weekday: weekday,
            opensAt: const Duration(hours: 7),
            closesAt: const Duration(hours: 18),
          ),
          throwsA(isA<AssertionError>()),
        );
      }
    });
  });
}
