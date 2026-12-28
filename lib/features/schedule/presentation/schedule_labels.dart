import 'package:intl/intl.dart';
import 'package:shift_planner/core/utils/dates.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';
import 'package:shift_planner/features/schedule/domain/entities/joined_shift.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rest_time_rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/rules/shift_length_rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/violation_detail.dart';

// The words the schedule shows for the domain's values. Kept in one place,
// so the domain stays free of display text and a translation later only
// touches this file.

/// "Sales" or "Baker", under a person's name.
String jobLabel(JobFunction job) => switch (job) {
  JobFunction.seller => 'Sales',
  JobFunction.baker => 'Baker',
};

/// The reason on a hatched day, e.g. "Exam".
String absenceLabel(AbsenceType type) => switch (type) {
  AbsenceType.sick => 'Sick',
  AbsenceType.leave => 'Leave',
  AbsenceType.exam => 'Exam',
  AbsenceType.other => 'Away',
};

/// How many problems the week has, for the header: "No issues", "1 issue",
/// "3 issues".
String issueCountLabel(int count) => switch (count) {
  0 => 'No issues',
  1 => '1 issue',
  _ => '$count issues',
};

/// Who or where an issue is about, and when, above its sentence in the
/// issues panel: "Wed 16 · Lien", "Sat 19 · Gent", or "Lien · whole week"
/// for a problem with the week as a whole.
String issueContextLabel(RuleViolation violation, ScheduleContext context) {
  final shift = context.shifts
      .where((shift) => shift.id == violation.shiftId)
      .firstOrNull;
  final personId = violation.personId ?? shift?.personId;
  final who =
      context.people[personId]?.firstName ??
      context.locations[violation.locationId]?.name;
  final day = shift?.day ?? violation.date;

  return day == null
      ? [?who, 'whole week'].join(' · ')
      : [DateFormat('EEE d').format(day), ?who].join(' · ');
}

/// What is wrong, in a short sentence, e.g. on a shift bar's tooltip.
/// [violationMessage] says it with names, days and hours.
String ruleMessage(RuleId rule) => switch (rule) {
  RuleId.shiftLength => 'A shift is 3 to 10 hours long.',
  RuleId.workingDay => 'More than 10 hours of work in one day.',
  RuleId.overlap => 'Overlaps another shift.',
  RuleId.restTime => 'Less than 11 hours of rest before this shift.',
  RuleId.studentWeekday => 'Students normally work weekends only.',
  RuleId.functionMismatch => 'Not their usual kind of location.',
  RuleId.duringAbsence => 'Planned during an absence.',
  RuleId.overContract => 'More hours than in the contract.',
  RuleId.noSellerCoverage => 'No sales staff in this shop.',
  RuleId.closedLocation => 'The location is closed that day.',
};

/// What is wrong, saying who, when, where and how much, so the manager can
/// decide without looking anything up, e.g. "Overlaps Tom's shift on
/// Tuesday 15, 07:00-15:00 in Gent."
///
/// [context] is the schedule the rules judged, so it holds the violation's
/// shift. Falls back to [ruleMessage] when it does not know enough.
String violationMessage(RuleViolation violation, ScheduleContext context) {
  final person = context.people[violation.personId];
  final name = person?.firstName;
  final checkedShift = context.shifts
      .where((shift) => shift.id == violation.shiftId)
      .firstOrNull;

  final sentence = switch ((violation.rule, violation.detail)) {
    (RuleId.overlap, ConflictingShift(:final shift)) when name != null =>
      "Overlaps $name's shift on ${_shiftLabel(shift, context)}.",
    (RuleId.restTime, ConflictingShift(:final shift))
        when name != null && checkedShift != null =>
      _restMessage(name, checkedShift, shift, context),
    (RuleId.shiftLength, TimeLimit(:final actual)) =>
      'This shift is ${_hours(actual)}. Shifts are '
          '${ShiftLengthRule.minLength.inHours} to '
          '${_hours(ShiftLengthRule.maxLength)} long.',
    (RuleId.workingDay, TimeLimit(:final actual, :final limit))
        when name != null && checkedShift != null =>
      '$name works ${_hours(actual)} on ${_day(checkedShift.day)}. '
          'At most ${_hours(limit)} a day.',
    (RuleId.duringAbsence, DuringAbsence(:final absence)) when name != null =>
      '$name ${_absentAs(absence.type)} ${_absenceDays(absence)}.',
    (RuleId.overContract, TimeLimit(:final actual, :final limit))
        when name != null =>
      '$name has ${_hours(actual)} this week, '
          '${_hours(actual - limit)} over the ${_hours(limit)} contract.',
    (RuleId.studentWeekday, _) when name != null =>
      '$name is a student and normally works weekends only.',
    (RuleId.functionMismatch, _) when person != null => _functionMessage(
      person.firstName,
      person.jobFunction,
    ),
    (RuleId.noSellerCoverage, _) => _coverageMessage(violation, context),
    (RuleId.closedLocation, _) when checkedShift != null => _closedMessage(
      checkedShift,
      context,
    ),
    _ => null,
  };

  return sentence ?? ruleMessage(violation.rule);
}

/// What saving a joined shift does, e.g. "Joins Tom's 07:00-15:00 shift.
/// Saved as one shift: 07:00-17:00 (10 h)."
String joinedShiftMessage(JoinedShift joined, ScheduleContext context) {
  final shift = joined.shift;
  final name = context.people[shift.personId]?.firstName;
  final owner = name == null ? 'the' : "$name's";
  final joinedTimes = joined.joinedShifts.map(_times).join(' and ');
  final shifts = joined.joinedShifts.length == 1 ? 'shift' : 'shifts';
  return 'Joins $owner $joinedTimes $shifts. Saved as one shift: '
      '${_times(shift)} (${_hours(shift.duration)}).';
}

/// What the snack bar says once a shift is saved: "Added Tom on Monday 14,
/// 07:00-13:00." for a new shift on its own, otherwise what the shift is
/// now, e.g. "Tom's shift on Tuesday 15 is now 07:00-17:00." for an edited
/// shift or one that joined another.
String savedShiftMessage(
  JoinedShift joined,
  ScheduleContext context, {
  required bool wasNew,
}) {
  final shift = joined.shift;
  final name = context.people[shift.personId]?.firstName ?? 'Someone';
  return wasNew && !joined.isJoined
      ? 'Added $name on ${_day(shift.day)}, ${_times(shift)}.'
      : "$name's shift on ${_day(shift.day)} is now ${_times(shift)}.";
}

/// What the snack bar says once a shift is deleted, e.g. "Deleted Tom's
/// shift on Tuesday 15, 07:00-15:00."
String deletedShiftMessage(Shift shift, ScheduleContext context) {
  final name = context.people[shift.personId]?.firstName ?? 'Someone';
  return "Deleted $name's shift on ${_day(shift.day)}, ${_times(shift)}.";
}

String _restMessage(
  String name,
  Shift checkedShift,
  Shift neighbourShift,
  ScheduleContext context,
) {
  final rest = _hours(RestTimeRule.restBetween(checkedShift, neighbourShift));
  final beforeOrAfter = neighbourShift.start.isBefore(checkedShift.start)
      ? 'after'
      : 'before';
  return "Only $rest rest $beforeOrAfter $name's shift on "
      '${_shiftLabel(neighbourShift, context)}. '
      '${_hours(RestTimeRule.minRest)} is the minimum.';
}

String _functionMessage(String name, JobFunction job) => switch (job) {
  JobFunction.baker =>
    '$name is a baker. Bakers normally work in the bakehouse.',
  JobFunction.seller =>
    '$name works in sales. Sales staff normally work in a shop.',
};

/// "Gent is closed on Monday 14.", or with the closure's reason: "Gent is
/// closed on Friday 25: Christmas."
String? _closedMessage(Shift shift, ScheduleContext context) {
  final location = context.locations[shift.locationId];
  if (location == null) return null;
  final closedOn = '${location.name} is closed on ${_day(shift.day)}';
  return switch (context.closureOn(location.id, shift.day)) {
    final closure? => '$closedOn: ${closure.reason}.',
    null => '$closedOn.',
  };
}

String? _coverageMessage(RuleViolation violation, ScheduleContext context) {
  final location = context.locations[violation.locationId];
  final date = violation.date;
  if (location == null || date == null) return null;
  return 'No sales staff in ${location.name} on ${_day(date)}.';
}

/// "Tuesday 15, 07:00-15:00 in Gent".
String _shiftLabel(Shift shift, ScheduleContext context) {
  final location = context.locations[shift.locationId]?.name;
  final where = location == null ? '' : ' in $location';
  return '${_day(shift.day)}, ${_times(shift)}$where';
}

/// "07:00-15:00".
String _times(Shift shift) =>
    '${clockTime(shift.start)}-${clockTime(shift.end)}';

/// "Tuesday 15".
String _day(DateTime day) => DateFormat('EEEE d').format(day);

/// "38" for whole hours, "37.5" otherwise.
String hoursLabel(double hours) => hours == hours.roundToDouble()
    ? hours.toStringAsFixed(0)
    : hours.toStringAsFixed(1);

/// "11 h", or "7.5 h" when it is not a whole hour.
String _hours(Duration time) => '${hoursLabel(time.inMinutes / 60)} h';

/// "is on leave", "is sick", ... as in "Ellen is on leave".
String _absentAs(AbsenceType type) => switch (type) {
  AbsenceType.sick => 'is sick',
  AbsenceType.leave => 'is on leave',
  AbsenceType.exam => 'has an exam',
  AbsenceType.other => 'is away',
};

/// "on Thursday 17", or "from Thursday 17 to Friday 18".
String _absenceDays(Absence absence) {
  final firstDay = absence.start;
  // The end is exclusive: an absence until Saturday 00:00 ends on Friday.
  final lastDay = absence.end.subtract(const Duration(minutes: 1));
  final isOneDay =
      firstDay.year == lastDay.year &&
      firstDay.month == lastDay.month &&
      firstDay.day == lastDay.day;
  return isOneDay
      ? 'on ${_day(firstDay)}'
      : 'from ${_day(firstDay)} to ${_day(lastDay)}';
}
