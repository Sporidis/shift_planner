import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_preview.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

/// Slide the start and length: the bar glides along, as in the dialog.
@widgetbook.UseCase(name: 'Playground', type: ShiftPreview)
Widget buildShiftPreviewPlayground(BuildContext context) {
  final day = DateTime(2026, 12, 15);
  final from = context.knobs.double.slider(
    label: 'Start (h)',
    initialValue: 7,
    min: 0,
    max: 23.5,
    divisions: 47,
  );
  final hours = context.knobs.double.slider(
    label: 'Length (h)',
    initialValue: 8,
    min: 1,
    max: 12,
    divisions: 22,
  );
  final color = context.knobs.object.dropdown(
    label: 'Location color',
    options: LocationColor.values,
    labelBuilder: (color) => color.name,
  );
  final isBlocked = context.knobs.boolean(label: 'Blocked');
  final start = day.add(Duration(minutes: (from * 60).round()));

  return SizedBox(
    width: 360,
    child: ShiftPreview(
      day: day,
      start: start,
      end: start.add(Duration(minutes: (hours * 60).round())),
      color: color,
      isBlocked: isBlocked,
    ),
  );
}
