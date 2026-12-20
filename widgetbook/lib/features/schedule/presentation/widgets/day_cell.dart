import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/day_cell.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_bar.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

final _day = DateTime(2026, 12, 15);

/// About the width of one day column on a laptop.
const _cellWidth = 160.0;

ShiftBar _bar(
  double from,
  double to, {
  LocationColor color = LocationColor.blue,
  List<String> warnings = const [],
}) {
  Duration at(double hours) => Duration(minutes: (hours * 60).round());
  return ShiftBar(
    start: _day.add(at(from)),
    end: _day.add(at(to)),
    color: color,
    locationName: 'Gent',
    warnings: warnings,
    onTap: () {},
  );
}

@widgetbook.UseCase(name: 'Playground', type: DayCell)
Widget buildDayCellPlayground(BuildContext context) {
  final hasShift = context.knobs.boolean(
    label: 'Has a shift',
    initialValue: true,
  );
  final from = context.knobs.double.slider(
    label: 'Start (h)',
    initialValue: 7,
    min: 1,
    max: 23,
    divisions: 44,
  );
  final hours = context.knobs.double.slider(
    label: 'Length (h)',
    initialValue: 8,
    min: 1,
    max: 12,
    divisions: 22,
  );
  final hasAbsence = context.knobs.boolean(label: 'Absent');
  final width = context.knobs.double.slider(
    label: 'Width',
    initialValue: _cellWidth,
    min: 60,
    max: 240,
  );

  return SizedBox(
    width: width,
    child: DayCell(
      day: _day,
      shifts: [if (hasShift) _bar(from, from + hours)],
      absenceLabel: hasAbsence ? 'Exam' : null,
      onAdd: () {},
    ),
  );
}

/// Every kind of day next to each other, with the grid's lines between
/// them. Hover the empty days to see the +.
@widgetbook.UseCase(name: 'Every kind of day', type: DayCell)
Widget buildDayCellKinds(BuildContext context) {
  final line = BorderSide(color: Theme.of(context).colorScheme.outlineVariant);
  final days = [
    [_bar(7, 15)],
    [_bar(3, 11, color: LocationColor.amber)],
    [
      _bar(14, 18, warnings: ['Lien is a student.']),
    ],
    [_bar(7, 8.5)],
    [_bar(19, 23)],
    <ShiftBar>[],
  ];

  // Scrolls sideways on a phone viewport instead of overflowing.
  return SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, shifts) in days.indexed)
              DecoratedBox(
                decoration: BoxDecoration(
                  border: i == 0 ? null : Border(left: line),
                ),
                child: SizedBox(
                  width: _cellWidth,
                  child: DayCell(day: _day, shifts: shifts, onAdd: () {}),
                ),
              ),
            DecoratedBox(
              decoration: BoxDecoration(border: Border(left: line)),
              child: SizedBox(
                width: _cellWidth,
                child: DayCell(day: _day, absenceLabel: 'Leave', onAdd: () {}),
              ),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text(
            'Normal · bakehouse · breaks a rule · short (1.5 h) · '
            'past 22:00 · free (hover) · absent',
          ),
        ),
      ],
    ),
  );
}
