import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';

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

/// What is wrong, in a sentence, e.g. on a shift bar's tooltip.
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
};
