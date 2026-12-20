import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/location_group_header.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

/// The header spans a whole schedule row.
const _rowWidth = 600.0;

@widgetbook.UseCase(name: 'Playground', type: LocationGroupHeader)
Widget buildLocationGroupHeaderPlayground(BuildContext context) {
  final name = context.knobs.string(label: 'Location', initialValue: 'Gent');
  final color = context.knobs.object.dropdown(
    label: 'Location color',
    options: LocationColor.values,
    labelBuilder: (color) => color.name,
  );
  final peopleCount = context.knobs.int.slider(
    label: 'People',
    initialValue: 4,
    min: 1,
    max: 12,
  );
  final hasLead = context.knobs.boolean(label: 'Has lead');
  final leadName = context.knobs.string(
    label: 'Lead name',
    initialValue: 'Tom',
  );

  return SizedBox(
    width: _rowWidth,
    child: LocationGroupHeader(
      name: name,
      color: color,
      peopleCount: peopleCount,
      leadName: hasLead ? leadName : null,
    ),
  );
}

/// Gent and the bakehouse as on the design sheet: a shop with a lead, and
/// the bakehouse, which has none.
@widgetbook.UseCase(name: 'Design rows', type: LocationGroupHeader)
Widget buildLocationGroupHeaderDesignRows(BuildContext context) {
  return const SizedBox(
    width: _rowWidth,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LocationGroupHeader(
          name: 'Gent',
          color: LocationColor.blue,
          peopleCount: 4,
          leadName: 'Tom',
        ),
        Divider(),
        LocationGroupHeader(
          name: 'Bakehouse',
          color: LocationColor.amber,
          peopleCount: 3,
        ),
      ],
    ),
  );
}

@widgetbook.UseCase(name: 'Long names, narrow', type: LocationGroupHeader)
Widget buildLocationGroupHeaderLongNames(BuildContext context) {
  return const SizedBox(
    width: 320,
    child: LocationGroupHeader(
      name: 'Destelbergen',
      color: LocationColor.purple,
      peopleCount: 12,
      leadName: 'Alexandra-Charlotte',
    ),
  );
}
