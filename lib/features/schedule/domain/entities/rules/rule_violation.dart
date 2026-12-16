import 'package:meta/meta.dart';

/// Blocking rules stop saving; warnings are shown but allowed
enum Severity { block, warn }

/// Which rule was broken. The UI turns this into text, so the domain stays
/// free of display strings (and translations stay possible).
enum RuleId {
  shiftLength,
  overlap,
  restTime,
  studentWeekday,
  functionMismatch,
  duringAbsence,
  overContract,
  noSellerCoverage,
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
  });

  final RuleId rule;
  final Severity severity;
  final String? shiftId;
  final String? personId;
  final String? locationId;

  /// For day-level problems like coverage: the day, at midnight.
  final DateTime? date;

  @override
  String toString() => 'RuleViolation($rule, $severity, shift: $shiftId)';
}

/// Helpers on a list of violations.
extension RuleViolations on Iterable<RuleViolation> {
  /// Whether any violation stops the shift from being saved.
  bool get hasBlocking =>
      any((violation) => violation.severity == Severity.block);
}
