import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/schedule/domain/entities/rules/rule_violation.dart';

void main() {
  test('toString shows the rule, severity and shift', () {
    const violation = RuleViolation(
      rule: RuleId.overlap,
      severity: Severity.block,
      shiftId: 's1',
    );

    expect(
      violation.toString(),
      'RuleViolation(RuleId.overlap, Severity.block, shift: s1)',
    );
  });
}
