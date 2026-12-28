import 'package:meta/meta.dart';
import 'package:shift_planner/features/schedule/domain/rules/violation_detail.dart';

/// Blocking rules stop saving; warnings are shown but allowed
enum Severity { block, warn }

/// Which rule was broken. The UI turns this into text, so the domain stays
/// free of display strings (and translations stay possible).
enum RuleId {
  shiftLength,
  workingDay,
  overlap,
  restTime,
  studentWeekday,
  functionMismatch,
  duringAbsence,
  overContract,
  noSellerCoverage,
  closedLocation,
}

/// One broken rule, with what it is about.
@immutable
final class RuleViolation {
  const new({
    required this.rule,
    required this.severity,
    this.shiftId,
    this.personId,
    this.locationId,
    this.date,
    this.detail,
  });

  final RuleId rule;
  final Severity severity;
  final String? shiftId;
  final String? personId;
  final String? locationId;

  /// For day-level problems like coverage: the day, at midnight.
  final DateTime? date;

  /// The facts behind it, for a message that says who, when and how much.
  /// `null` when the rule itself says it all.
  final ViolationDetail? detail;

  @override
  String toString() => 'RuleViolation($rule, $severity, shift: $shiftId)';
}

/// Helpers on a list of violations.
extension RuleViolations on Iterable<RuleViolation> {
  /// Whether any violation stops the shift from being saved.
  bool get hasBlocking =>
      any((violation) => violation.severity == Severity.block);
}
