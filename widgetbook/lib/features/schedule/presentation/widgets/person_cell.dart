import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/person_cell.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

/// The width of the timeline's first column.
const _cellWidth = 252.0;

@widgetbook.UseCase(name: 'Playground', type: PersonCell)
Widget buildPersonCellPlayground(BuildContext context) {
  final name = context.knobs.string(label: 'Name', initialValue: 'Tom Peeters');
  final job = context.knobs.object.dropdown(
    label: 'Job',
    options: const ['Sales', 'Baker'],
  );
  final scheduled = context.knobs.double.slider(
    label: 'Scheduled (h)',
    initialValue: 32,
    max: 50,
    divisions: 100,
  );
  final contract = context.knobs.double.slider(
    label: 'Contract (h)',
    initialValue: 38,
    min: 8,
    max: 40,
    divisions: 32,
  );
  final isLead = context.knobs.boolean(label: 'Lead');
  final color = context.knobs.object.dropdown(
    label: 'Location color (lead only)',
    options: LocationColor.values,
    labelBuilder: (color) => color.name,
  );
  final isStudent = context.knobs.boolean(label: 'Student');

  return SizedBox(
    width: _cellWidth,
    child: PersonCell(
      name: name,
      jobLabel: job,
      scheduled: scheduled,
      contract: contract,
      leadColor: isLead ? color : null,
      isStudent: isStudent,
    ),
  );
}

/// The three rows from the design: a lead, a student, and someone over
/// their contract. The dividers stand in for the timeline's row borders.
@widgetbook.UseCase(name: 'Design rows', type: PersonCell)
Widget buildPersonCellDesignRows(BuildContext context) {
  return const SizedBox(
    width: _cellWidth,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PersonCell(
          name: 'Tom Peeters',
          jobLabel: 'Sales',
          scheduled: 38,
          contract: 38,
          leadColor: LocationColor.blue,
        ),
        Divider(),
        PersonCell(
          name: 'Lien Maes',
          jobLabel: 'Sales',
          scheduled: 12,
          contract: 16,
          isStudent: true,
        ),
        Divider(),
        PersonCell(
          name: 'Bram Jacobs',
          jobLabel: 'Baker',
          scheduled: 40,
          contract: 38,
        ),
      ],
    ),
  );
}

@widgetbook.UseCase(name: 'Long name', type: PersonCell)
Widget buildPersonCellLongName(BuildContext context) {
  return const SizedBox(
    width: _cellWidth,
    child: PersonCell(
      name: 'Alexandra Vandenbroucke-Verstraeten',
      jobLabel: 'Sales',
      scheduled: 37.5,
      contract: 38,
      leadColor: LocationColor.amber,
    ),
  );
}
