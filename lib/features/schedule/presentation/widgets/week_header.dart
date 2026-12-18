import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/utils/dates.dart';

class WeekHeader extends StatelessWidget {
  const new({
    required this.weekStart,
    required this.onPrevious,
    required this.onNext,
    super.key,
  });

  static const previousKey = Key('week-previous');
  static const nextKey = Key('week-next');

  ///Monday of the shown week.
  final DateTime weekStart;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    //Digits all the same width, so the bar does not jiggle between weeks
    const tabular = [FontFeature.tabularFigures()];

    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s5),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        spacing: AppSpace.s3,
        children: [
          Text('Schedule', style: muted),
          Text('/', style: muted?.copyWith(color: AppTokens.of(context).faint)),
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
          Flexible(
            child: Text(
              weekRangeLabel(weekStart),
              style: muted?.copyWith(fontFeatures: tabular),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}
