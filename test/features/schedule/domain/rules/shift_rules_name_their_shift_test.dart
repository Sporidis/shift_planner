import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/locations/domain/entities/closure.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';

/// Every shift rule must say which shift it is about: the timeline puts the
/// message on that shift's bar, and the shift dialog only keeps what is
/// about the shift being filled in. A rule that forgets it goes unseen.
void main() {
  test('every broken shift rule names its shift and person', () {
    DateTime at(int day, int hour) => DateTime(2026, 12, 14 + day, hour);
    Shift shift(String id, int day, int from, int to) => Shift(
      id: id,
      personId: 'lien',
      locationId: 'bakehouse',
      start: at(day, from),
      end: at(day, to),
    );

    // One weekday shift that breaks every shift rule at once: too short,
    // overlapping, too long a day, too little rest, a student on a weekday,
    // a seller in the bakehouse, during an absence, and on a day the
    // bakehouse is closed.
    final candidate = shift('candidate', 1, 7, 9);
    final context = ScheduleContext(
      weekStart: DateTime(2026, 12, 14),
      locations: const {
        'bakehouse': Location(
          id: 'bakehouse',
          name: 'Bakehouse',
          type: LocationType.bakehouse,
          color: LocationColor.amber,
        ),
      },
      people: const {
        'lien': Person(
          id: 'lien',
          firstName: 'Lien',
          lastName: 'Maes',
          jobFunction: JobFunction.seller,
          contractHours: 16,
          homeLocationId: 'gent',
          isStudent: true,
        ),
      },
      shifts: [
        shift('late-before', 0, 18, 23),
        shift('same-time', 1, 8, 12),
        shift('later-that-day', 1, 13, 21),
      ],
      closures: [
        Closure(locationId: 'bakehouse', date: at(1, 0), reason: 'Repairs'),
      ],
      absences: [
        Absence(
          id: 'exam',
          personId: 'lien',
          start: at(1, 0),
          end: at(2, 0),
          type: AbsenceType.exam,
        ),
      ],
    );

    final violations = const RulesEngine.standard().checkShift(
      candidate,
      context,
    );

    // Every shift rule fired: otherwise this test proves nothing.
    expect(
      violations,
      hasLength(const RulesEngine.standard().shiftRules.length),
    );
    for (final violation in violations) {
      expect(violation.shiftId, 'candidate', reason: '${violation.rule}');
      expect(violation.personId, 'lien', reason: '${violation.rule}');
    }
  });
}
