import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

void main() {
  Absence buildAbsence({
    String id = 'a1',
    DateTime? start,
    DateTime? end,
    AbsenceType type = AbsenceType.sick,
    String? reason,
  }) => Absence(
    id: id,
    personId: 'p1',
    start: start ?? DateTime(2026, 12, 7, 8),
    end: end ?? DateTime(2026, 12, 7, 12),
    type: type,
    reason: reason,
  );

  /// A shift on 7 Dec 2026 from [startHour] to [endHour].
  Shift shiftAt(int startHour, int endHour) => Shift(
    id: 's1',
    personId: 'p1',
    locationId: 'loc1',
    start: DateTime(2026, 12, 7, startHour),
    end: DateTime(2026, 12, 7, endHour),
  );

  group('Absence', () {
    test('has no reason by default', () {
      expect(buildAbsence().reason, isNull);
    });

    test('toString lists all fields', () {
      expect(
        buildAbsence(reason: 'Flu').toString(),
        'Absence(id: a1, personId: p1, '
        'start: 2026-12-07 08:00:00.000, '
        'end: 2026-12-07 12:00:00.000, '
        'type: AbsenceType.sick, reason: Flu)',
      );
    });
  });

  group('Absence.overlaps', () {
    // The absence runs from 08:00 to 12:00 on 7 Dec 2026.
    final absence = buildAbsence();

    test('is true when the shift starts during the absence', () {
      expect(absence.overlaps(shiftAt(10, 14)), isTrue);
    });

    test('is true when the shift ends during the absence', () {
      expect(absence.overlaps(shiftAt(6, 10)), isTrue);
    });

    test('is true when the shift is inside the absence', () {
      expect(absence.overlaps(shiftAt(9, 11)), isTrue);
    });

    test('is true when the absence is inside the shift', () {
      expect(absence.overlaps(shiftAt(6, 14)), isTrue);
    });

    test('is false when the shift starts as the absence ends', () {
      expect(absence.overlaps(shiftAt(12, 16)), isFalse);
    });

    test('is false when the shift ends as the absence starts', () {
      expect(absence.overlaps(shiftAt(4, 8)), isFalse);
    });

    test('is false for a shift on another day', () {
      final shift = Shift(
        id: 's1',
        personId: 'p1',
        locationId: 'loc1',
        start: DateTime(2026, 12, 8, 8),
        end: DateTime(2026, 12, 8, 12),
      );

      expect(absence.overlaps(shift), isFalse);
    });

    test('covers every day of a multi-day absence', () {
      final leave = buildAbsence(
        type: AbsenceType.leave,
        start: DateTime(2026, 12),
        end: DateTime(2026, 12, 14),
      );

      expect(leave.overlaps(shiftAt(8, 12)), isTrue);
    });
  });

  group('Absence equality', () {
    test('absences with the same fields are equal and share a hashCode', () {
      final a = buildAbsence(reason: 'Flu');
      final b = buildAbsence(reason: 'Flu');

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('absences with a different field are not equal', () {
      final absence = buildAbsence();

      expect(absence, isNot(buildAbsence(id: 'a2')));
      expect(absence, isNot(buildAbsence(start: DateTime(2026, 12, 7, 9))));
      expect(absence, isNot(buildAbsence(end: DateTime(2026, 12, 7, 13))));
      expect(absence, isNot(buildAbsence(type: AbsenceType.leave)));
      expect(absence, isNot(buildAbsence(reason: 'Flu')));
    });

    test('absences for different people are not equal', () {
      final absence = buildAbsence();
      final other = Absence(
        id: absence.id,
        personId: 'p2',
        start: absence.start,
        end: absence.end,
        type: absence.type,
      );

      expect(absence, isNot(other));
    });
  });

  group('Absence.copyWith', () {
    test('without arguments returns an equal absence', () {
      final absence = buildAbsence(reason: 'Flu');

      expect(absence.copyWith(), absence);
    });

    test('replaces only the given fields', () {
      final copy = buildAbsence().copyWith(
        type: AbsenceType.exam,
        end: DateTime(2026, 12, 7, 16),
        reason: 'Exam week',
      );

      expect(copy.id, 'a1');
      expect(copy.personId, 'p1');
      expect(copy.start, DateTime(2026, 12, 7, 8));
      expect(copy.end, DateTime(2026, 12, 7, 16));
      expect(copy.type, AbsenceType.exam);
      expect(copy.reason, 'Exam week');
    });

    test('keeps the reason when not given', () {
      final copy = buildAbsence(reason: 'Flu').copyWith(id: 'a2');

      expect(copy.reason, 'Flu');
    });
  });

  group('Absence.withoutReason', () {
    test('clears the reason', () {
      expect(buildAbsence(reason: 'Flu').withoutReason().reason, isNull);
    });

    test('keeps all other fields', () {
      final absence = buildAbsence();

      expect(absence.copyWith(reason: 'Flu').withoutReason(), absence);
    });
  });
}
