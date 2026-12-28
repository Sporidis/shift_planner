import 'package:flutter/material.dart';
import 'package:shift_planner/features/schedule/presentation/shift_choices.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/person_picker.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;
import 'package:widgetbook_workspace/features/schedule/sample_schedule.dart';

/// The sample week's people for a shift in Gent: pick a day and open the
/// list to see who is free, working or absent.
@widgetbook.UseCase(name: 'Sample week', type: PersonPicker)
Widget buildPersonPickerSample(BuildContext context) {
  final dayIndex = context.knobs.int.slider(
    label: 'Day (0 = Monday)',
    initialValue: 1,
    max: 6,
  );
  final day = DateTime(
    sampleMonday.year,
    sampleMonday.month,
    sampleMonday.day + dayIndex,
  );

  return SizedBox(
    width: 300,
    child: PersonPicker(
      choices: personChoices(
        schedule: sampleSchedule(),
        day: day,
        locationId: 'gent',
      ),
      personId: 'tom',
      dayLabel: 'day ${day.day}',
      onChanged: (_) {},
    ),
  );
}
