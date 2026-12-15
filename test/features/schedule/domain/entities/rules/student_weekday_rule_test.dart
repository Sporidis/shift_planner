import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/student_weekday_rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

void main() {
  const rule = StudentWeekdayRule();

  /// A shift of p1 in the week of Mon 7 Dec 2026, on [weekday]
  /// (use DateTime.monday … DateTime.sunday), starting at [hour].
  Shift shiftOn(int weekday, {int hour = 8}) {
    final start = DateTime(2026, 12, 6 + weekday, hour);
    return Shift(
      id: 's1',
      personId: 'p1',
      locationId: 'loc1',
      start: start,
      end: start.add(const Duration(hours: 8)),
    );
  }

  /// p1, a seller; [isStudent] is what this rule cares about.
  Person person({bool isStudent = true}) {
    return Person(
      id: 'p1',
      firstName: 'Lien',
      lastName: 'Maes',
      jobFunction: JobFunction.seller,
      contractHours: 16,
      homeLocationId: 'loc1',
      isStudent: isStudent,
    );
  }

  ScheduleContext contextWith(Person person) =>
      ScheduleContext(people: {person.id: person});

  test('warns when a student works on a weekday', () {
    final violation = rule.check(
      shiftOn(DateTime.monday),
      contextWith(person()),
    );

    expect(violation?.rule, RuleId.studentWeekday);
    expect(violation?.severity, Severity.warn);
    expect(violation?.shiftId, 's1');
    expect(violation?.personId, 'p1');
  });

  test('allows a student on Saturday', () {
    final violation = rule.check(
      shiftOn(DateTime.saturday),
      contextWith(person()),
    );

    expect(violation, isNull);
  });

  test('allows a student on Sunday', () {
    final violation = rule.check(
      shiftOn(DateTime.sunday),
      contextWith(person()),
    );

    expect(violation, isNull);
  });

  test('allows a non-student on a weekday', () {
    final violation = rule.check(
      shiftOn(DateTime.monday),
      contextWith(person(isStudent: false)),
    );

    expect(violation, isNull);
  });

  test('ignores a shift of an unknown person', () {
    final violation = rule.check(
      shiftOn(DateTime.monday),
      const ScheduleContext(),
    );

    expect(violation, isNull);
  });

  test('warns when a student starts a night shift on Friday at 22:00', () {
    final violation = rule.check(
      shiftOn(DateTime.friday, hour: 22),
      contextWith(person()),
    );

    expect(violation?.rule, RuleId.studentWeekday);
    expect(violation?.severity, Severity.warn);
  });
}
