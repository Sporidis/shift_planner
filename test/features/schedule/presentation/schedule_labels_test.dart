import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/locations/domain/entities/closure.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';
import 'package:shift_planner/features/schedule/domain/entities/joined_shift.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/rules/violation_detail.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_labels.dart';

void main() {
  group('hoursLabel', () {
    test('drops .0 on whole hours', () {
      expect(hoursLabel(38), '38');
    });

    test('keeps one decimal otherwise', () {
      expect(hoursLabel(37.5), '37.5');
    });
  });

  test('counts the issues of a week', () {
    expect(issueCountLabel(0), 'No issues');
    expect(issueCountLabel(1), '1 issue');
    expect(issueCountLabel(3), '3 issues');
  });

  test('names both jobs', () {
    expect(jobLabel(JobFunction.seller), 'Sales');
    expect(jobLabel(JobFunction.baker), 'Baker');
  });

  test('gives every absence a short label', () {
    expect(absenceLabel(AbsenceType.exam), 'Exam');
    for (final type in AbsenceType.values) {
      expect(absenceLabel(type), isNotEmpty, reason: type.name);
    }
  });

  test('gives every rule its own sentence', () {
    final messages = RuleId.values.map(ruleMessage).toList();

    expect(messages, everyElement(endsWith('.')));
    // No two rules may read the same: the user could not tell them apart.
    expect(messages.toSet(), hasLength(RuleId.values.length));
  });

  group('issueContextLabel', () {
    const tom = Person(
      id: 'tom',
      firstName: 'Tom',
      lastName: 'Peeters',
      jobFunction: JobFunction.seller,
      homeLocationId: 'gent',
      contractHours: 38,
    );
    final context = ScheduleContext(
      locations: const {
        'gent': Location(
          id: 'gent',
          name: 'Gent',
          type: LocationType.shop,
          color: LocationColor.blue,
        ),
      },
      people: const {'tom': tom},
      shifts: [
        Shift(
          id: 's-tom',
          personId: 'tom',
          locationId: 'gent',
          start: DateTime(2026, 12, 16, 7),
          end: DateTime(2026, 12, 16, 15),
        ),
      ],
    );

    test("names the shift's day and person", () {
      const violation = RuleViolation(
        rule: RuleId.restTime,
        severity: Severity.warn,
        shiftId: 's-tom',
      );

      expect(issueContextLabel(violation, context), 'Wed 16 · Tom');
    });

    test('names the day and shop of a coverage gap', () {
      final violation = RuleViolation(
        rule: RuleId.noSellerCoverage,
        severity: Severity.warn,
        locationId: 'gent',
        date: DateTime(2026, 12, 19),
      );

      expect(issueContextLabel(violation, context), 'Sat 19 · Gent');
    });

    test('says when it is about the whole week', () {
      const violation = RuleViolation(
        rule: RuleId.overContract,
        severity: Severity.warn,
        personId: 'tom',
      );

      expect(issueContextLabel(violation, context), 'Tom · whole week');
    });
  });

  group('violationMessage', () {
    /// A shift on [day] Dec 2026 from [from] to [to] (hours).
    Shift shift(String id, String personId, int day, int from, int to) => Shift(
      id: id,
      personId: personId,
      locationId: 'gent',
      start: DateTime(2026, 12, day, from),
      end: DateTime(2026, 12, day, to),
    );

    Person person(String id, String firstName, JobFunction job) => Person(
      id: id,
      firstName: firstName,
      lastName: 'Test',
      jobFunction: job,
      contractHours: 38,
      homeLocationId: 'gent',
    );

    final morningShift = shift('morning', 'tom', 15, 7, 15);
    final afternoonShift = shift('afternoon', 'tom', 15, 15, 18);
    final context = ScheduleContext(
      people: {
        'tom': person('tom', 'Tom', JobFunction.seller),
        'jonas': person('jonas', 'Jonas', JobFunction.baker),
      },
      locations: const {
        'gent': Location(
          id: 'gent',
          name: 'Gent',
          type: LocationType.shop,
          color: LocationColor.blue,
        ),
        'melle': Location(
          id: 'melle',
          name: 'Melle',
          type: LocationType.shop,
          color: LocationColor.green,
        ),
      },
      shifts: [morningShift, afternoonShift],
    );

    String messageFor(
      RuleId rule, {
      String personId = 'tom',
      String? shiftId = 'afternoon',
      ViolationDetail? detail,
      ScheduleContext? inContext,
    }) => violationMessage(
      RuleViolation(
        rule: rule,
        severity: Severity.block,
        personId: personId,
        shiftId: shiftId,
        detail: detail,
      ),
      inContext ?? context,
    );

    test('says which location is closed on which day', () {
      expect(
        messageFor(RuleId.closedLocation),
        'Gent is closed on Tuesday 15.',
      );
    });

    test('gives the reason of a closure', () {
      final closedForStocktaking = ScheduleContext(
        locations: context.locations,
        people: context.people,
        shifts: context.shifts,
        closures: [
          Closure(
            locationId: 'gent',
            date: DateTime(2026, 12, 15),
            reason: 'Stocktaking',
          ),
        ],
      );

      expect(
        messageFor(RuleId.closedLocation, inContext: closedForStocktaking),
        'Gent is closed on Tuesday 15: Stocktaking.',
      );
    });

    test('names the overlapping shift: day, times and location', () {
      expect(
        messageFor(RuleId.overlap, detail: ConflictingShift(morningShift)),
        "Overlaps Tom's shift on Tuesday 15, 07:00-15:00 in Gent.",
      );
    });

    test('says how much rest there is, and after which shift', () {
      final eveningShift = shift('evening', 'jonas', 17, 13, 21);
      final earlyShift = shift('early', 'jonas', 18, 4, 12);

      expect(
        messageFor(
          RuleId.restTime,
          personId: 'jonas',
          shiftId: 'early',
          detail: ConflictingShift(eveningShift),
          inContext: context.withShift(earlyShift),
        ),
        "Only 7 h rest after Jonas's shift on Thursday 17, 13:00-21:00 "
        'in Gent. 11 h is the minimum.',
      );
    });

    test('says how long a shift is', () {
      expect(
        messageFor(
          RuleId.shiftLength,
          detail: const TimeLimit(
            actual: Duration(hours: 2),
            limit: Duration(hours: 3),
          ),
        ),
        'This shift is 2 h. Shifts are 3 to 10 h long.',
      );
    });

    test('says how long the working day is', () {
      expect(
        messageFor(
          RuleId.workingDay,
          detail: const TimeLimit(
            actual: Duration(hours: 11),
            limit: Duration(hours: 10),
          ),
        ),
        'Tom works 11 h on Tuesday 15. At most 10 h a day.',
      );
    });

    test('names the days of an absence', () {
      final leave = Absence(
        id: 'leave',
        personId: 'tom',
        start: DateTime(2026, 12, 17),
        end: DateTime(2026, 12, 19),
        type: AbsenceType.leave,
      );

      expect(
        messageFor(RuleId.duringAbsence, detail: DuringAbsence(leave)),
        'Tom is on leave from Thursday 17 to Friday 18.',
      );
    });

    test('names the single day of a one-day absence', () {
      final exam = Absence(
        id: 'exam',
        personId: 'tom',
        start: DateTime(2026, 12, 17),
        end: DateTime(2026, 12, 18),
        type: AbsenceType.exam,
      );

      expect(
        messageFor(RuleId.duringAbsence, detail: DuringAbsence(exam)),
        'Tom has an exam on Thursday 17.',
      );
    });

    test('says how far over the contract someone is', () {
      expect(
        messageFor(
          RuleId.overContract,
          shiftId: null,
          detail: const TimeLimit(
            actual: Duration(hours: 41, minutes: 30),
            limit: Duration(hours: 38),
          ),
        ),
        'Tom has 41.5 h this week, 3.5 h over the 38 h contract.',
      );
    });

    test('says what a baker in a shop normally does', () {
      expect(
        messageFor(RuleId.functionMismatch, personId: 'jonas'),
        'Jonas is a baker. Bakers normally work in the bakehouse.',
      );
    });

    test('names the shop and day without sales staff', () {
      final violation = RuleViolation(
        rule: RuleId.noSellerCoverage,
        severity: Severity.warn,
        locationId: 'melle',
        date: DateTime(2026, 12, 15),
      );

      expect(
        violationMessage(violation, context),
        'No sales staff in Melle on Tuesday 15.',
      );
    });

    test('says what a joined shift becomes', () {
      final joined = joinTouchingShifts(shift('afternoon', 'tom', 15, 15, 17), [
        morningShift,
      ]);

      expect(
        joinedShiftMessage(joined, context),
        "Joins Tom's 07:00-15:00 shift. Saved as one shift: "
        '07:00-17:00 (10 h).',
      );
    });

    test('falls back to the short message when it lacks the facts', () {
      expect(
        messageFor(RuleId.overlap, personId: 'unknown'),
        ruleMessage(RuleId.overlap),
      );
    });
    test('says a new shift was added: who, when', () {
      final added = JoinedShift(
        shift: shift('new', 'tom', 14, 7, 13),
        joinedShifts: const [],
      );

      expect(
        savedShiftMessage(added, context, wasNew: true),
        'Added Tom on Monday 14, 07:00-13:00.',
      );
    });

    test('says what a joined shift has become', () {
      final joined = joinTouchingShifts(shift('afternoon', 'tom', 15, 15, 17), [
        morningShift,
      ]);

      expect(
        savedShiftMessage(joined, context, wasNew: true),
        "Tom's shift on Tuesday 15 is now 07:00-17:00.",
      );
    });

    test('says what an edited shift has become', () {
      final edited = JoinedShift(
        shift: shift('morning', 'tom', 15, 8, 16),
        joinedShifts: const [],
      );

      expect(
        savedShiftMessage(edited, context, wasNew: false),
        "Tom's shift on Tuesday 15 is now 08:00-16:00.",
      );
    });

    test('says which shift was deleted', () {
      expect(
        deletedShiftMessage(shift('morning', 'tom', 15, 7, 15), context),
        "Deleted Tom's shift on Tuesday 15, 07:00-15:00.",
      );
    });
  });
}
