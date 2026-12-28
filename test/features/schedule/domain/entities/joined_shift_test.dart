import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/schedule/domain/entities/joined_shift.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

void main() {
  /// A shift of Tom in Gent on Tue 15 Dec 2026 from [from] to [to] (hours).
  Shift shift(String id, int from, int to) => Shift(
    id: id,
    personId: 'tom',
    locationId: 'gent',
    start: DateTime(2026, 12, 15, from),
    end: DateTime(2026, 12, 15, to),
  );

  final morningShift = shift('morning', 7, 12);
  final eveningShift = shift('evening', 15, 18);

  test('leaves a shift that touches nothing as it is', () {
    final newShift = shift('new', 13, 14);

    final joined = joinTouchingShifts(newShift, [morningShift, eveningShift]);

    expect(joined.shift, newShift);
    expect(joined.isJoined, isFalse);
    expect(joined.replacedIds, isEmpty);
  });

  test('joins a shift that starts where an existing one ends', () {
    final joined = joinTouchingShifts(shift('new', 12, 14), [morningShift]);

    expect(joined.isJoined, isTrue);
    expect(joined.joinedShifts, [morningShift]);
    expect(joined.shift.start, morningShift.start);
    expect(joined.shift.end, DateTime(2026, 12, 15, 14));
  });

  test('keeps the id of the existing shift, so saving updates it', () {
    final joined = joinTouchingShifts(shift('new', 12, 14), [morningShift]);

    expect(joined.shift.id, 'morning');
    expect(joined.replacedIds, isEmpty);
  });

  test('joins the shifts before and after into one', () {
    // 07-12, then 12-15 fills the gap to the 15-18 shift.
    final joined = joinTouchingShifts(shift('new', 12, 15), [
      eveningShift,
      morningShift,
    ]);

    expect(joined.shift.id, 'morning');
    expect(joined.shift.start, morningShift.start);
    expect(joined.shift.end, eveningShift.end);
    expect(joined.joinedShifts, [morningShift, eveningShift]);
    expect(joined.replacedIds, ['evening']);
  });

  test(
    'keeps the id of a shift being edited, and replaces what it touches',
    () {
      // Tom's morning shift is moved to 12-15, right before his evening one.
      final editedShift = shift('morning', 12, 15);

      final joined = joinTouchingShifts(editedShift, [
        eveningShift,
      ], keepOwnId: true);

      expect(joined.shift.id, 'morning');
      expect(joined.shift.start, DateTime(2026, 12, 15, 12));
      expect(joined.shift.end, eveningShift.end);
      expect(joined.replacedIds, ['evening']);
    },
  );
}
