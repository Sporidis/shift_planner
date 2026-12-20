import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/utils/dates.dart';

/// What a week without shifts shows instead of a blank grid: what is going
/// on, and the two ways to fill it.
class EmptyWeek extends StatelessWidget {
  const new({
    required this.weekStart,
    required this.onNewShift,
    this.onCopyLastWeek,
    super.key,
  });

  static const copyButtonKey = Key('empty-week-copy');
  static const newShiftButtonKey = Key('empty-week-new-shift');

  /// Monday of the empty week.
  final DateTime weekStart;

  final VoidCallback onNewShift;

  /// `null` when last week is empty too: then there is nothing to copy.
  final VoidCallback? onCopyLastWeek;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final week = isoWeekOf(weekStart);
    // Not week - 1: the week before week 1 is week 52 or 53.
    final lastWeek = isoWeekOf(
      DateTime(weekStart.year, weekStart.month, weekStart.day - 7),
    );
    final onCopyLastWeek = this.onCopyLastWeek;

    return Center(
      child: ConstrainedBox(
        // Short lines read better than text across a whole screen.
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s3,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Week $week is empty',
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                onCopyLastWeek == null
                    ? 'Start with a first shift. Next week you can copy this '
                          'one and adjust what is different.'
                    : 'Most weeks look alike. Copy week $lastWeek and adjust '
                          'what is different, or start from scratch.',
                style: text.bodyMedium?.copyWith(color: muted, height: 1.5),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s1),
                child: Wrap(
                  spacing: AppSpace.s2,
                  runSpacing: AppSpace.s2,
                  children: [
                    if (onCopyLastWeek != null)
                      FilledButton(
                        key: copyButtonKey,
                        onPressed: onCopyLastWeek,
                        child: Text('Copy week $lastWeek'),
                      ),
                    // The main action when there is nothing to copy.
                    if (onCopyLastWeek == null)
                      FilledButton(
                        key: newShiftButtonKey,
                        onPressed: onNewShift,
                        child: const Text('New shift'),
                      )
                    else
                      OutlinedButton(
                        key: newShiftButtonKey,
                        onPressed: onNewShift,
                        child: const Text('New shift'),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
