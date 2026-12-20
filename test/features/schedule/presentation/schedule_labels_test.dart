import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_labels.dart';

void main() {
  test('names both jobs', () {
    expect(jobLabel(JobFunction.seller), 'Sales');
    expect(jobLabel(JobFunction.baker), 'Baker');
  });

  test('gives every absence a short label', () {
    expect(absenceLabel(AbsenceType.exam), 'Exam');
    for (final type in AbsenceType.values) {
      expect(absenceLabel(type), isNotEmpty, reason: type.name);
    }
  });

  test('gives every rule its own sentence', () {
    final messages = RuleId.values.map(ruleMessage).toList();

    expect(messages, everyElement(endsWith('.')));
    // No two rules may read the same: the user could not tell them apart.
    expect(messages.toSet(), hasLength(RuleId.values.length));
  });
}
