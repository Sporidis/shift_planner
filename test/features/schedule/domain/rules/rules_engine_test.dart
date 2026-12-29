import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';

/// A shift rule that always returns [severity] for the shift it checks,
/// or nothing when [severity] is null.
final class _FakeShiftRule implements ShiftRule {
  const new(this.rule, [this.severity]);

  final RuleId rule;
  final Severity? severity;

  @override
  RuleViolation? check(Shift shift, ScheduleContext context) {
    final severity = this.severity;
    if (severity == null) return null;
    return RuleViolation(rule: rule, severity: severity, shiftId: shift.id);
  }
}

/// A week rule that always returns [violations].
final class _FakeWeekRule implements WeekRule {
  const new(this.violations);

  final List<RuleViolation> violations;

  @override
  List<RuleViolation> check(ScheduleContext context) => violations;
}

void main() {
  Shift shift(String id) => Shift(
    id: id,
    personId: 'p1',
    locationId: 'loc1',
    start: DateTime(2026, 12, 7, 8),
    end: DateTime(2026, 12, 7, 16),
  );

  group('checkShift', () {
    test('returns nothing when every rule passes', () {
      const engine = RulesEngine(
        shiftRules: [
          _FakeShiftRule(RuleId.shiftLength),
          _FakeShiftRule(RuleId.overlap),
        ],
        weekRules: [],
      );

      expect(engine.checkShift(shift('s1'), const ScheduleContext()), isEmpty);
    });

    test('collects violations from every shift rule', () {
      const engine = RulesEngine(
        shiftRules: [
          _FakeShiftRule(RuleId.overlap, Severity.block),
          _FakeShiftRule(RuleId.shiftLength),
          _FakeShiftRule(RuleId.restTime, Severity.warn),
        ],
        weekRules: [],
      );

      final violations = engine.checkShift(
        shift('s1'),
        const ScheduleContext(),
      );

      expect(
        violations.map((violation) => violation.rule),
        unorderedEquals([RuleId.overlap, RuleId.restTime]),
      );
    });
  });

  group('checkWeek', () {
    test('runs the shift rules for every shift in the week', () {
      const engine = RulesEngine(
        shiftRules: [_FakeShiftRule(RuleId.restTime, Severity.warn)],
        weekRules: [],
      );

      final violations = engine.checkWeek(
        ScheduleContext(shifts: [shift('s1'), shift('s2')]),
      );

      expect(
        violations.map((violation) => violation.shiftId),
        unorderedEquals(['s1', 's2']),
      );
    });

    test('adds the violations of the week rules', () {
      const engine = RulesEngine(
        shiftRules: [],
        weekRules: [
          _FakeWeekRule([
            RuleViolation(
              rule: RuleId.overContract,
              severity: Severity.warn,
              personId: 'p1',
            ),
          ]),
        ],
      );

      final violations = engine.checkWeek(const ScheduleContext());

      expect(violations.single.rule, RuleId.overContract);
    });

    test('only judges the shifts that start in the week', () {
      const engine = RulesEngine(
        shiftRules: [_FakeShiftRule(RuleId.restTime, Severity.warn)],
        weekRules: [],
      );
      final sundayBefore = Shift(
        id: 'sunday',
        personId: 'p1',
        locationId: 'loc1',
        start: DateTime(2026, 12, 6, 20),
        end: DateTime(2026, 12, 6, 23),
      );

      final violations = engine.checkWeek(
        ScheduleContext(
          weekStart: DateTime(2026, 12, 7),
          shifts: [sundayBefore, shift('s1')],
        ),
      );

      expect(violations.map((violation) => violation.shiftId), ['s1']);
    });
  });

  group('hasBlocking', () {
    test('is true when at least one violation blocks', () {
      const violations = [
        RuleViolation(rule: RuleId.restTime, severity: Severity.warn),
        RuleViolation(rule: RuleId.overlap, severity: Severity.block),
      ];

      expect(violations.hasBlocking, isTrue);
    });

    test('is false when there are only warnings', () {
      const violations = [
        RuleViolation(rule: RuleId.restTime, severity: Severity.warn),
      ];

      expect(violations.hasBlocking, isFalse);
    });
  });

  group('checkWeekRules', () {
    test('runs only the week rules, not the shift rules', () {
      const engine = RulesEngine(
        shiftRules: [_FakeShiftRule(RuleId.restTime, Severity.warn)],
        weekRules: [
          _FakeWeekRule([
            RuleViolation(
              rule: RuleId.overContract,
              severity: Severity.warn,
              personId: 'p1',
            ),
          ]),
        ],
      );

      final violations = engine.checkWeekRules(
        ScheduleContext(shifts: [shift('s1')]),
      );

      expect(violations.map((violation) => violation.rule), [
        RuleId.overContract,
      ]);
    });
  });

  test('standard engine blocks an overlapping shift', () {
    const engine = RulesEngine.standard();
    final existing = shift('s1');
    final overlapping = shift('s2');

    final violations = engine.checkShift(
      overlapping,
      ScheduleContext(shifts: [existing]),
    );

    expect(violations.hasBlocking, isTrue);
  });
}
