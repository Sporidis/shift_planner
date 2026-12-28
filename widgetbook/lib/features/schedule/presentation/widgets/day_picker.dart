import 'package:flutter/material.dart';
import 'package:shift_planner/features/schedule/presentation/shift_choices.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/day_picker.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;
import 'package:widgetbook_workspace/features/schedule/sample_schedule.dart';

/// Tom's week in the sample: dots where he works, and the chosen day
/// follows a tap.
@widgetbook.UseCase(name: "Tom's week", type: DayPicker)
Widget buildDayPickerTom(BuildContext context) => const _DayPickerDemo();

class _DayPickerDemo extends StatefulWidget {
  const new();

  @override
  State<_DayPickerDemo> createState() => _DayPickerDemoState();
}

class _DayPickerDemoState extends State<_DayPickerDemo> {
  late DateTime _day = _days[1];

  static final List<DateTime> _days = [
    for (var day = 0; day < DateTime.daysPerWeek; day++)
      DateTime(sampleMonday.year, sampleMonday.month, sampleMonday.day + day),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 300,
      child: DayPicker(
        choices: dayChoices(
          schedule: sampleSchedule(),
          personId: 'tom',
          locationId: 'gent',
          days: _days,
        ),
        day: _day,
        onChanged: (day) => setState(() => _day = day),
      ),
    );
  }
}
