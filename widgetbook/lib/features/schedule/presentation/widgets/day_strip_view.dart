import 'package:flutter/material.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/presentation/day_strip.dart';
import 'package:shift_planner/features/schedule/presentation/shift_draft.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/day_strip_view.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;
import 'package:widgetbook_workspace/features/schedule/sample_schedule.dart';

/// The strip for a draft in the sample week, [day] days after its Monday.
Widget _stripFor(
  String personId,
  String locationId,
  int day, {
  required int from,
  required int to,
}) {
  final draft = ShiftDraft(
    personId: personId,
    locationId: locationId,
    day: DateTime(
      sampleMonday.year,
      sampleMonday.month,
      sampleMonday.day + day,
    ),
    startTime: Duration(hours: from),
    endTime: Duration(hours: to),
  );
  final check = checkDraft(
    draft,
    sampleSchedule(),
    const RulesEngine.standard(),
  );
  return SizedBox(width: 440, child: DayStripView(strip: buildDayStrip(check)));
}

/// Move the new shift around with the knobs and watch the bars.
@widgetbook.UseCase(name: 'Playground', type: DayStripView)
Widget buildDayStripPlayground(BuildContext context) {
  final from = context.knobs.int.slider(
    label: 'Start',
    initialValue: 15,
    min: 3,
  );
  final hours = context.knobs.int.slider(
    label: 'Hours',
    initialValue: 3,
    min: 1,
    max: 10,
  );
  return _stripFor('lien', 'gent', 3, from: from, to: from + hours);
}

/// Tom already works that morning: his shift turns red and the new one
/// goes under it.
@widgetbook.UseCase(name: 'Overlap', type: DayStripView)
Widget buildDayStripOverlap(BuildContext context) =>
    _stripFor('tom', 'gent', 1, from: 7, to: 13);
