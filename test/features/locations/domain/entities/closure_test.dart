import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/locations/domain/entities/closure.dart';

void main() {
  final closure = Closure(
    locationId: 'loc1',
    date: DateTime(2026, 12, 25),
    reason: 'Christmas',
  );

  group('Closure.copyWith', () {
    test('without arguments returns an equal closure', () {
      expect(closure.copyWith(), closure);
    });

    test('replaces only the given fields', () {
      final copy = closure.copyWith(reason: 'Renovation');

      expect(copy.locationId, 'loc1');
      expect(copy.date, DateTime(2026, 12, 25));
      expect(copy.reason, 'Renovation');
    });
  });

  group('Closure equality', () {
    test('closures with the same fields are equal and share a hashCode', () {
      final other = Closure(
        locationId: 'loc1',
        date: DateTime(2026, 12, 25),
        reason: 'Christmas',
      );

      expect(other, closure);
      expect(other.hashCode, closure.hashCode);
    });

    test('closures with a different field are not equal', () {
      expect(closure, isNot(closure.copyWith(locationId: 'loc2')));
      expect(closure, isNot(closure.copyWith(date: DateTime(2026, 12, 26))));
      expect(closure, isNot(closure.copyWith(reason: 'Renovation')));
    });
  });

  test('toString lists all fields', () {
    expect(
      closure.toString(),
      'Closure(locationId: loc1, date: 2026-12-25 00:00:00.000, '
      'reason: Christmas)',
    );
  });
}
