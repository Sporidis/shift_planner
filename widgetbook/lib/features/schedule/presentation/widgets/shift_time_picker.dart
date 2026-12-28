import 'package:flutter/material.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_time_picker.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

/// Drag both handles; the times above follow, in half hours.
@widgetbook.UseCase(name: 'Playground', type: ShiftTimePicker)
Widget buildShiftTimePickerPlayground(BuildContext context) =>
    const _TimePickerDemo();

class _TimePickerDemo extends StatefulWidget {
  const new();

  @override
  State<_TimePickerDemo> createState() => _TimePickerDemoState();
}

class _TimePickerDemoState extends State<_TimePickerDemo> {
  Duration _start = const Duration(hours: 7);
  Duration _end = const Duration(hours: 13);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 272,
      child: ShiftTimePicker(
        start: _start,
        end: _end,
        length: _end - _start,
        onChanged: (start, end) => setState(() {
          _start = start;
          _end = end;
        }),
      ),
    );
  }
}
