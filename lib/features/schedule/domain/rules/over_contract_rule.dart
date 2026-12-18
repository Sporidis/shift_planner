import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';

/// Warns when a person is scheduled for more hours than their contract.
///
/// Only a warning: overtime is allowed, but Sarah wants to see it.
/// With a [ScheduleContext.weekStart], only shifts that start in that week
/// count: the context may also hold the days around it, for other rules.
final class OverContractRule implements WeekRule {
  const new();

  @override
  List<RuleViolation> check(ScheduleContext context) {
    // Step 1: add up the scheduled time per person, within the week.
    final scheduled = <String, Duration>{};
    for (final shift in context.shifts) {
      if (!_isInWeek(shift, context.weekStart)) continue;
      scheduled[shift.personId] =
          (scheduled[shift.personId] ?? Duration.zero) + shift.duration;
    }

    // Step 2: compare each total once with the contract.
    return [
      for (final MapEntry(key: personId, value: total) in scheduled.entries)
        if (context.people[personId] case final person?)
          if (total > _contractOf(person.contractHours))
            RuleViolation(
              rule: RuleId.overContract,
              severity: Severity.warn,
              personId: personId,
            ),
    ];
  }

  Duration _contractOf(double hours) => Duration(minutes: (hours * 60).round());

  /// Without a [weekStart] every shift counts.
  bool _isInWeek(Shift shift, DateTime? weekStart) {
    if (weekStart == null) return true;
    final weekEnd = DateTime(
      weekStart.year,
      weekStart.month,
      weekStart.day + 7,
    );
    return !shift.start.isBefore(weekStart) && shift.start.isBefore(weekEnd);
  }
}
