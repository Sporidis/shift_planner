import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_bar.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

@widgetbook.UseCase(name: 'Playground', type: ShiftBar)
Widget buildShiftBarPlayground(BuildContext context) {
  final color = context.knobs.object.dropdown(
    label: 'Location color',
    options: LocationColor.values,
    labelBuilder: (color) => color.name,
  );
  final startHour = context.knobs.int.slider(
    label: 'Start hour',
    initialValue: 7,
    min: 3,
    max: 20,
  );
  final halfPast = context.knobs.boolean(label: 'Start at half past');
  final hours = context.knobs.int.slider(
    label: 'Length (h)',
    initialValue: 8,
    min: 3,
    max: 10,
  );
  final warning = context.knobs.boolean(label: 'Breaks a rule');
  final width = context.knobs.double.slider(
    label: 'Width',
    initialValue: 120,
    min: 44,
    max: 240,
  );

  final start = DateTime(2026, 12, 15, startHour, halfPast ? 30 : 0);
  return SizedBox(
    width: width,
    height: 24,
    child: ShiftBar(
      start: start,
      end: start.add(Duration(hours: hours)),
      color: color,
      locationName: 'Ghent',
      warnings: [if (warning) 'Lien is a student and normally works weekends.'],
      onTap: () {},
    ),
  );
}

@widgetbook.UseCase(name: 'All colors', type: ShiftBar)
Widget buildShiftBarAllColors(BuildContext context) {
  return Column(
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpace.s2,
    children: [
      for (final color in LocationColor.values)
        SizedBox(
          width: 120,
          height: 24,
          child: ShiftBar(
            start: DateTime(2026, 12, 15, 7),
            end: DateTime(2026, 12, 15, 15),
            color: color,
            locationName: color.name,
            onTap: () {},
          ),
        ),
    ],
  );
}

@widgetbook.UseCase(name: 'Narrowest (44 px)', type: ShiftBar)
Widget buildShiftBarNarrow(BuildContext context) {
  return SizedBox(
    width: 44,
    height: 24,
    child: ShiftBar(
      start: DateTime(2026, 12, 15, 7, 30),
      end: DateTime(2026, 12, 15, 15, 30),
      color: LocationColor.blue,
      locationName: 'Ghent',
      onTap: () {},
    ),
  );
}
