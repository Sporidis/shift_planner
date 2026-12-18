import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/features/schedule/presentation/providers/selected_week_provider.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_header.dart';

class SchedulePage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekStart = ref.watch(selectedWeekProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WeekHeader(
          weekStart: weekStart,
          onPrevious: () => ref.read(selectedWeekProvider.notifier).previous(),
          onNext: () => ref.read(selectedWeekProvider.notifier).next(),
        ),
        // TODO(sporidis): Add the timeline here
        const Expanded(child: Center(child: Text('Schedule Page'))),
      ],
    );
  }
}
