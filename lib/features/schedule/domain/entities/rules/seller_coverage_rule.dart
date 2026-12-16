import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/entities/schedule_context.dart';

/// Warns when an open shop has no seller on a day of the week.
///
/// Only a warning and only in the overview: a week being planned is always
/// incomplete. Known simplification: one seller that day is enough, even if
/// they don't cover all opening hours.
final class SellerCoverageRule implements WeekRule {
  const new();

  @override
  List<RuleViolation> check(ScheduleContext context) {
    final weekStart = context.weekStart;
    if (weekStart == null) return [];

    final violations = <RuleViolation>[];
    final shops = context.locations.values.where(
      (location) => location.type == LocationType.shop,
    );

    for (final shop in shops) {
      for (var i = 0; i < DateTime.daysPerWeek; i++) {
        final day = _dayOf(weekStart, i);
        if (!_isOpen(shop, day, context)) continue;
        if (_hasSeller(shop, day, context)) continue;

        violations.add(
          RuleViolation(
            rule: RuleId.noSellerCoverage,
            severity: Severity.warn,
            locationId: shop.id,
            date: day,
          ),
        );
      }
    }
    return violations;
  }

  /// Day [i] of the week starting at [weekStart] (0 = Monday).
  ///
  /// Built from year/month/day instead of adding 24 h, so a daylight-saving
  /// change can't shift the day.
  DateTime _dayOf(DateTime weekStart, int i) =>
      DateTime(weekStart.year, weekStart.month, weekStart.day + i);

  bool _isOpen(Location shop, DateTime day, ScheduleContext context) {
    final hasHours = context.openingHours.any(
      (hours) => hours.locationId == shop.id && hours.weekday == day.weekday,
    );
    final isClosed = context.closures.any(
      (closure) =>
          closure.locationId == shop.id && _isSameDay(closure.date, day),
    );
    return hasHours && !isClosed;
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _hasSeller(Location shop, DateTime day, ScheduleContext context) {
    return context.shifts.any(
      (shift) =>
          shift.locationId == shop.id &&
          _isSameDay(shift.start, day) &&
          context.people[shift.personId]?.jobFunction == JobFunction.seller,
    );
  }
}
