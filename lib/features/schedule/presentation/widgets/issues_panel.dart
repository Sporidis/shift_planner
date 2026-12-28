import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/presentation/week_grid.dart';

/// Everything wrong in the week, one issue under the other: when and who,
/// then what is wrong. Tapping one reports it, so the page can show where
/// it is.
///
/// Only the list: the page decides whether it sits beside the week or in a
/// bottom sheet.
class IssuesPanel extends StatelessWidget {
  const new({required this.issues, this.onIssueTap, super.key});

  /// In the order to show them: the most urgent first.
  final List<GridIssue> issues;

  final void Function(GridIssue issue)? onIssueTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s4,
            AppSpace.s4,
            AppSpace.s4,
            AppSpace.s2,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Issues',
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              if (issues.isNotEmpty && onIssueTap != null)
                Text(
                  'Tap to locate',
                  style: text.bodySmall?.copyWith(
                    color: AppTokens.of(context).faint,
                  ),
                ),
            ],
          ),
        ),
        if (issues.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s4,
              vertical: AppSpace.s2,
            ),
            child: Text(
              'Nothing to fix. Every shop is covered and no rule is broken.',
              style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
          )
        else
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: issues.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final issue = issues[index];
                final onIssueTap = this.onIssueTap;
                return _IssueTile(
                  issue,
                  onTap: onIssueTap == null ? null : () => onIssueTap(issue),
                );
              },
            ),
          ),
      ],
    );
  }
}

/// One issue: a dot and when and who, then the sentence.
class _IssueTile extends StatelessWidget {
  const new(this.issue, {required this.onTap});

  final GridIssue issue;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final isBlocking = issue.violation.severity == Severity.block;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s4,
          vertical: AppSpace.s3,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s1,
          children: [
            Row(
              spacing: AppSpace.s2,
              children: [
                // Red for what has to be fixed, orange for what only
                // deserves a look. The words say it too, for those who
                // can't tell the colors apart.
                Icon(
                  isBlocking
                      ? Icons.error_outline
                      : Icons.warning_amber_rounded,
                  size: 14,
                  color: isBlocking ? colors.error : AppTokens.of(context).warn,
                  semanticLabel: isBlocking ? 'Must fix' : 'Warning',
                ),
                Expanded(
                  child: Text(
                    issue.context,
                    style: text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            Text(issue.message, style: text.bodyMedium),
          ],
        ),
      ),
    );
  }
}
