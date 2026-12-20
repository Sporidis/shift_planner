import 'package:flutter/material.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/rule_message_list.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

/// Turn rules on and off: the blocking ones always come first.
@widgetbook.UseCase(name: 'Playground', type: RuleMessageList)
Widget buildRuleMessageListPlayground(BuildContext context) {
  final violations = [
    for (final (rule, severity) in const [
      (RuleId.overlap, Severity.block),
      (RuleId.shiftLength, Severity.block),
      (RuleId.studentWeekday, Severity.warn),
      (RuleId.restTime, Severity.warn),
      (RuleId.overContract, Severity.warn),
    ])
      if (context.knobs.boolean(
        label: rule.name,
        initialValue: rule == RuleId.studentWeekday,
      ))
        RuleViolation(rule: rule, severity: severity),
  ];

  return SizedBox(width: 420, child: RuleMessageList(violations: violations));
}

/// Every rule at once: the longest the list gets.
@widgetbook.UseCase(name: 'Every rule', type: RuleMessageList)
Widget buildRuleMessageListAll(BuildContext context) {
  return SizedBox(
    width: 420,
    child: RuleMessageList(
      violations: [
        for (final rule in RuleId.values)
          RuleViolation(
            rule: rule,
            severity: rule == RuleId.overlap || rule == RuleId.shiftLength
                ? Severity.block
                : Severity.warn,
          ),
      ],
    ),
  );
}
