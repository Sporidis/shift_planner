import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/utils/dates.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_labels.dart';

/// The bar above the week: which week it is, arrows to the weeks around
/// it, and how many issues it has.
class WeekHeader extends StatelessWidget {
  const new({
    required this.weekStart,
    required this.onPrevious,
    required this.onNext,
    this.issueCount,
    this.isIssuesPanelOpen = false,
    this.onIssuesPressed,
    super.key,
  });

  static const previousKey = Key('week-previous');
  static const nextKey = Key('week-next');
  static const issuesKey = Key('week-issues');

  ///Monday of the shown week.
  final DateTime weekStart;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  /// How many issues the week has; `null` while it loads, which hides the
  /// count rather than show a wrong "No issues".
  final int? issueCount;

  /// Whether the issues panel is open: the button looks pressed then.
  final bool isIssuesPanelOpen;

  /// Opens or closes the issues panel.
  final VoidCallback? onIssuesPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    //Digits all the same width, so the bar does not jiggle between weeks
    const tabular = [FontFeature.tabularFigures()];
    // A phone has no room for the "Schedule /" trail and a worded button:
    // the bottom bar already says where you are.
    final isWide = MediaQuery.sizeOf(context).width >= AppBreakpoints.wide;

    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s5),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        spacing: AppSpace.s3,
        children: [
          if (isWide) ...[
            Text('Schedule', style: muted),
            Text(
              '/',
              style: muted?.copyWith(color: AppTokens.of(context).faint),
            ),
          ],
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                key: previousKey,
                tooltip: 'Previous Week',
                onPressed: onPrevious,
                iconSize: 18,
                visualDensity: VisualDensity.compact,
                color: colors.onSurfaceVariant,
                icon: const Icon(Icons.chevron_left),
              ),
              Semantics(
                header: true,
                child: Text('Week ${isoWeekOf(weekStart)}'),
              ),
              IconButton(
                key: nextKey,
                tooltip: 'Next Week',
                onPressed: onNext,
                iconSize: 18,
                visualDensity: VisualDensity.compact,
                color: colors.onSurfaceVariant,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          // Takes the room that is left, so the issues button sits at the
          // far end.
          Expanded(
            child: Text(
              weekRangeLabel(weekStart),
              style: muted?.copyWith(fontFeatures: tabular),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          if (issueCount case final count?)
            _IssuesButton(
              count: count,
              isPanelOpen: isIssuesPanelOpen,
              isCompact: !isWide,
              onPressed: onIssuesPressed,
            ),
        ],
      ),
    );
  }
}

/// "3 issues" with a warning icon, or a quiet "No issues": the way into
/// the issues panel. [isCompact] on phones: only the icon and the number,
/// with the full words in the tooltip.
class _IssuesButton extends StatelessWidget {
  const new({
    required this.count,
    required this.isPanelOpen,
    required this.isCompact,
    required this.onPressed,
  });

  final int count;
  final bool isPanelOpen;
  final bool isCompact;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hasIssues = count > 0;
    final label = issueCountLabel(count);
    final icon = Icon(
      hasIssues ? Icons.warning_amber_rounded : Icons.check,
      size: 16,
      color: hasIssues ? AppTokens.of(context).warn : colors.onSurfaceVariant,
    );
    final style = OutlinedButton.styleFrom(
      visualDensity: VisualDensity.compact,
      backgroundColor: isPanelOpen ? colors.surfaceContainerHighest : null,
    );

    return Semantics(
      // Tells a screen reader the panel is open or closed, as a menu does.
      expanded: isPanelOpen,
      child: isCompact
          ? Tooltip(
              message: label,
              child: OutlinedButton.icon(
                key: WeekHeader.issuesKey,
                onPressed: onPressed,
                style: style,
                icon: icon,
                // Only the number; nothing at all when the week is clean.
                label: Text(hasIssues ? '$count' : ''),
              ),
            )
          : OutlinedButton.icon(
              key: WeekHeader.issuesKey,
              onPressed: onPressed,
              style: style,
              icon: icon,
              label: Text(label),
            ),
    );
  }
}
