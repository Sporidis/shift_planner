import 'package:flutter/material.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/presentation/week_grid.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_timeline.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;
import 'package:widgetbook_workspace/features/schedule/sample_schedule.dart';

@widgetbook.UseCase(name: 'A planned week', type: WeekTimeline)
Widget buildWeekTimelineWeek(BuildContext context) {
  final width = context.knobs.double.slider(
    label: 'Window width',
    initialValue: 1200,
    min: 600,
    max: 1600,
  );

  return SizedBox(
    width: width,
    height: 640,
    child: WeekTimeline(
      grid: _sampleGrid(),
      onShiftTap: (_) {},
      onAddShift: (_, _) {},
    ),
  );
}

/// The demo week, run through the real builder and the real rules, so the
/// gaps and warnings are the ones the app would show.
WeekGrid _sampleGrid() {
  final schedule = sampleSchedule();
  final violations = const RulesEngine.standard().checkWeek(schedule);
  return buildWeekGrid(schedule, violations);
}
