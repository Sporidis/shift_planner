import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/presentation/shift_draft.dart';

/// Tuesday 15 December 2026.
final _tuesday = DateTime(2026, 12, 15);

ShiftDraft _draft({int from = 7, int to = 15}) => ShiftDraft(
  personId: 'tom',
  locationId: 'gent',
  day: _tuesday,
  startTime: Duration(hours: from),
  endTime: Duration(hours: to),
);

Person _person(JobFunction job) => Person(
  id: 'p1',
  firstName: 'Test',
  lastName: 'Person',
  jobFunction: job,
  contractHours: 38,
  homeLocationId: 'home',
);

/// A week rule that reports exactly [violations], whatever it is shown.
final class _FakeWeekRule implements WeekRule {
  const new(this.violations);

  final List<RuleViolation> violations;

  @override
  List<RuleViolation> check(ScheduleContext context) => violations;
}

void main() {
  group('times', () {
    test('fall on the draft day', () {
      final draft = _draft();

      expect(draft.start, DateTime(2026, 12, 15, 7));
      expect(draft.end, DateTime(2026, 12, 15, 15));
      expect(draft.duration, const Duration(hours: 8));
    });

    test('run into the next day when the end is before the start', () {
      final draft = _draft(from: 22, to: 2);

      expect(draft.end, DateTime(2026, 12, 16, 2));
      expect(draft.duration, const Duration(hours: 4));
    });

    test('become a shift with the draft id until it is saved', () {
      final shift = _draft().toShift();

      expect(shift.id, ShiftDraft.draftId);
      expect(shift.start, _draft().start);
    });
  });

  group('suggested', () {
    test('starts a baker early, at their home location', () {
      final draft = ShiftDraft.suggested(_person(JobFunction.baker), _tuesday);

      expect(draft.locationId, 'home');
      expect(
        (draft.startTime, draft.endTime),
        (const Duration(hours: 4), const Duration(hours: 12)),
      );
    });

    test('starts a seller in the morning', () {
      final draft = ShiftDraft.suggested(
        _person(JobFunction.seller),
        DateTime(2026, 12, 15, 16, 30),
      );

      expect(draft.startTime, const Duration(hours: 7));
      // Whatever time was passed in, the draft's day is the day at midnight.
      expect(draft.day, _tuesday);
    });
  });

  test('copyWith changes only what it is given', () {
    final draft = _draft().copyWith(endTime: const Duration(hours: 13));

    expect(draft, _draft(to: 13));
    expect(draft, isNot(_draft()));
  });

  group('checkDraft', () {
    const context = ScheduleContext();

    RuleViolation violation(
      RuleId rule, {
      Severity severity = Severity.warn,
      String? shiftId,
      String? personId,
    }) => RuleViolation(
      rule: rule,
      severity: severity,
      shiftId: shiftId,
      personId: personId,
    );

    DraftCheck check(List<RuleViolation> found) => checkDraft(
      _draft(),
      context,
      RulesEngine(shiftRules: const [], weekRules: [_FakeWeekRule(found)]),
    );

    test('keeps what is about the draft', () {
      final result = check([
        violation(RuleId.restTime, shiftId: ShiftDraft.draftId),
      ]);

      expect(result.violations.single.rule, RuleId.restTime);
    });

    test('keeps the person going over their contract', () {
      final result = check([violation(RuleId.overContract, personId: 'tom')]);

      expect(result.violations.single.rule, RuleId.overContract);
    });

    test('leaves out the rest of the week', () {
      final result = check([
        violation(RuleId.restTime, shiftId: 'someone-else'),
        violation(RuleId.overContract, personId: 'lien'),
        violation(RuleId.noSellerCoverage),
      ]);

      expect(result.violations, isEmpty);
    });

    test('can save with warnings only', () {
      final result = check([
        violation(RuleId.studentWeekday, shiftId: ShiftDraft.draftId),
      ]);

      expect(result.warnings, hasLength(1));
      expect(result.canSave, isTrue);
    });

    test('cannot save with a blocking rule', () {
      final result = check([
        violation(
          RuleId.overlap,
          severity: Severity.block,
          shiftId: ShiftDraft.draftId,
        ),
      ]);

      expect(result.blocking, hasLength(1));
      expect(result.canSave, isFalse);
    });

    test('judges the draft with the real rules', () {
      // Two hours is too short: ShiftLengthRule blocks it.
      final result = checkDraft(
        _draft(to: 9),
        ScheduleContext(weekStart: DateTime(2026, 12, 14)),
        const RulesEngine.standard(),
      );

      expect(result.blocking.single.rule, RuleId.shiftLength);
    });

    group('with a shift right before it', () {
      final morningShift = Shift(
        id: 'morning',
        personId: 'tom',
        locationId: 'gent',
        start: DateTime(2026, 12, 15, 7),
        end: DateTime(2026, 12, 15, 15),
      );
      final context = ScheduleContext(
        weekStart: DateTime(2026, 12, 14),
        shifts: [morningShift],
      );

      test('joins it into one shift', () {
        final result = checkDraft(
          _draft(from: 15, to: 17),
          context,
          const RulesEngine.standard(),
        );

        expect(result.joined.joinedShifts, [morningShift]);
        expect(result.joined.shift.start, morningShift.start);
        expect(result.joined.shift.end, DateTime(2026, 12, 15, 17));
        expect(result.canSave, isTrue);
      });

      test('judges the joined shift: 07-18 is too long', () {
        final result = checkDraft(
          _draft(from: 15, to: 18),
          context,
          const RulesEngine.standard(),
        );

        expect(result.blocking.single.rule, RuleId.shiftLength);
        expect(result.blocking.single.shiftId, 'morning');
      });
    });
  });

  group('ScheduleContext.withShift', () {
    Shift shift(String id, int hour) => Shift(
      id: id,
      personId: 'tom',
      locationId: 'gent',
      start: DateTime(2026, 12, 15, hour),
      end: DateTime(2026, 12, 15, hour + 4),
    );

    test('adds a new shift', () {
      final context = ScheduleContext(shifts: [shift('a', 7)]);

      expect(context.withShift(shift('b', 13)).shifts, hasLength(2));
    });

    test('replaces the shift with the same id', () {
      final context = ScheduleContext(shifts: [shift('a', 7)]);

      final updated = context.withShift(shift('a', 13));

      expect(updated.shifts.single.start.hour, 13);
    });

    test('leaves out the shifts it replaces', () {
      final context = ScheduleContext(shifts: [shift('a', 7), shift('b', 13)]);

      final updated = context.withShift(shift('c', 9), replacing: ['b']);

      expect(updated.shifts.map((shift) => shift.id), ['a', 'c']);
    });
  });

  group('an existing shift', () {
    final tomsTuesday = Shift(
      id: 's-tom',
      personId: 'tom',
      locationId: 'gent',
      start: DateTime(2026, 12, 15, 7),
      end: DateTime(2026, 12, 15, 15),
    );

    test('becomes a draft with all its values', () {
      final draft = ShiftDraft.of(tomsTuesday);

      expect(draft.shiftId, 's-tom');
      expect(draft.personId, 'tom');
      expect(draft.locationId, 'gent');
      expect(draft.day, DateTime(2026, 12, 15));
      expect(draft.startTime, const Duration(hours: 7));
      expect(draft.endTime, const Duration(hours: 15));
    });

    test('keeps its id when turned back into a shift', () {
      expect(ShiftDraft.of(tomsTuesday).toShift(), tomsTuesday);
    });

    test('is not new; a draft for an empty spot is', () {
      expect(ShiftDraft.of(tomsTuesday).isNew, isFalse);
      expect(_draft().isNew, isTrue);
    });

    test('keeps its id through changes', () {
      final moved = ShiftDraft.of(tomsTuesday)
          .copyWith(startTime: const Duration(hours: 8));
      expect(moved.shiftId, 's-tom');
    });

    test('does not clash with its own older version', () {
      // Moving Tom's 07-15 to 08-16: the old 07-15 is still in the week.
      final moved = ShiftDraft.of(tomsTuesday).copyWith(
        startTime: const Duration(hours: 8),
        endTime: const Duration(hours: 16),
      );

      final result = checkDraft(
        moved,
        ScheduleContext(
          weekStart: DateTime(2026, 12, 14),
          shifts: [tomsTuesday],
        ),
        const RulesEngine.standard(),
      );

      expect(result.violations, isEmpty);
    });
  });
}
