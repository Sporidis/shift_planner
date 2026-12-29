import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/absence_rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/closed_location_rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/function_mismatch_rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/over_contract_rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/rest_time_rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/rules/seller_coverage_rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/shift_length_rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/shift_overlap_rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/student_weekday_rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/working_day_rule.dart';

/// Runs all planning rules. The only class the app talks to.
final class RulesEngine {
  /// An engine with exactly these rules. Tests pass fake rules here.
  const new({required this.shiftRules, required this.weekRules});

  /// The bakery's real rules.
  const new standard()
    : shiftRules = const [
        ShiftLengthRule(),
        WorkingDayRule(),
        ShiftOverlapRule(),
        RestTimeRule(),
        StudentWeekdayRule(),
        FunctionMismatchRule(),
        AbsenceRule(),
        ClosedLocationRule(),
      ],
      weekRules = const [OverContractRule(), SellerCoverageRule()];

  final List<ShiftRule> shiftRules;
  final List<WeekRule> weekRules;

  /// For the shift dialog: everything wrong with this one shift.
  List<RuleViolation> checkShift(Shift shift, ScheduleContext context) => [
    for (final rule in shiftRules) ?rule.check(shift, context),
  ];

  /// For the issues panel: everything wrong in the week.
  List<RuleViolation> checkWeek(ScheduleContext context) => [
    for (final shift in context.shiftsInWeek) ...checkShift(shift, context),
    ...checkWeekRules(context),
  ];

  /// Only the rules about the week as a whole, like contract hours and
  /// coverage: for the shift dialog, which checks its one shift itself.
  List<RuleViolation> checkWeekRules(ScheduleContext context) => [
    for (final rule in weekRules) ...rule.check(context),
  ];
}
