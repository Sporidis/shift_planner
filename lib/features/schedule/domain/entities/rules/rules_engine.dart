import 'package:shift_planner/features/schedule/domain/entities/rules/absence_rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/function_mismatch_rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/over_contract_rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rest_time_rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/seller_coverage_rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/shift_length_rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/shift_overlap_rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/student_weekday_rule.dart';
import 'package:shift_planner/features/schedule/domain/entities/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

/// Runs all planning rules. The only class the app talks to.
final class RulesEngine {
  /// An engine with exactly these rules. Tests pass fake rules here.
  const new({required this.shiftRules, required this.weekRules});

  /// The bakery's real rules.
  const new standard()
    : shiftRules = const [
        ShiftLengthRule(),
        ShiftOverlapRule(),
        RestTimeRule(),
        StudentWeekdayRule(),
        FunctionMismatchRule(),
        AbsenceRule(),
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
    for (final shift in context.shifts) ...checkShift(shift, context),
    for (final rule in weekRules) ...rule.check(context),
  ];
}
