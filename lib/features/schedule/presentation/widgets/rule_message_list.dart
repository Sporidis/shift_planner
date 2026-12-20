import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_labels.dart';

/// What the rules say about a shift, one line per broken rule: blocking
/// ones first, in the error color, then the warnings.
///
/// Screen readers announce the list again whenever it changes.
class RuleMessageList extends StatelessWidget {
  const new({required this.violations, super.key});

  final List<RuleViolation> violations;

  @override
  Widget build(BuildContext context) {
    final sorted = [
      ...violations.where((violation) => violation.severity == Severity.block),
      ...violations.where((violation) => violation.severity == Severity.warn),
    ];

    return Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s2,
        children: [for (final violation in sorted) _RuleMessage(violation)],
      ),
    );
  }
}

/// A colored dot and the rule's sentence.
class _RuleMessage extends StatelessWidget {
  const new(this.violation);

  final RuleViolation violation;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isBlocking = violation.severity == Severity.block;
    final text = Theme.of(context).textTheme.bodySmall;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s2,
      children: [
        Padding(
          // Lines the dot up with the middle of the first line of text.
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: isBlocking ? scheme.error : AppTokens.of(context).warn,
              shape: BoxShape.circle,
            ),
          ),
        ),
        Expanded(
          child: Text(
            ruleMessage(violation.rule),
            style: text?.copyWith(
              color: isBlocking ? scheme.error : scheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
