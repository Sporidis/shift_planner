import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/features/schedule/presentation/providers/selected_week_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_grid_provider.dart';
import 'package:shift_planner/features/schedule/presentation/week_grid.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/empty_week.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_header.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_timeline.dart';

/// The manager's week: the week header on top, and below it the timeline,
/// an empty week, a loading spinner or an error.
class SchedulePage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekStart = ref.watch(selectedWeekProvider);
    final week = ref.read(selectedWeekProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WeekHeader(
          weekStart: weekStart,
          onPrevious: week.previous,
          onNext: week.next,
        ),
        Expanded(
          child: _WeekBody(
            weekStart: weekStart,
            grid: ref.watch(weekGridProvider),
            onRetry: () => reloadSchedule(ref),
          ),
        ),
      ],
    );
  }
}

/// Picks what the week shows, from how far its data is.
class _WeekBody extends StatelessWidget {
  const new({
    required this.weekStart,
    required this.grid,
    required this.onRetry,
  });

  final DateTime weekStart;
  final AsyncValue<WeekGrid> grid;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (grid.hasError) return _LoadError(onRetry: onRetry);

    // While another week loads, the last one stays visible: no flash of a
    // spinner on every click of an arrow.
    final value = grid.value;
    if (value == null) return const Center(child: CircularProgressIndicator());

    // TODO(sporidis): open the shift dialog (#17) instead of the snack bar.
    void notYet() => ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('The shift dialog comes in the next step.')),
    );

    if (value.isEmpty) {
      return EmptyWeek(weekStart: weekStart, onNewShift: notYet);
    }
    return WeekTimeline(
      grid: value,
      onShiftTap: (_) => notYet(),
      onAddShift: (_, _) => notYet(),
    );
  }
}

/// Says the week could not be loaded, with a way to try again.
class _LoadError extends StatelessWidget {
  const new({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s3,
        children: [
          Text(
            "This week couldn't be loaded.",
            style: Theme.of(context).textTheme.titleMedium,
          ),
          OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}
