import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/day_header.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

/// The three shops, in the order the dots appear.
const List<({LocationColor color, String name})> _shops = [
  (name: 'Gent', color: LocationColor.blue),
  (name: 'Melle', color: LocationColor.green),
  (name: 'Destelbergen', color: LocationColor.purple),
];

/// The three shops with these states, in order.
List<ShopCoverage> _coverage(List<Coverage> states) => [
  for (final (i, shop) in _shops.indexed)
    (name: shop.name, color: shop.color, coverage: states[i]),
];

@widgetbook.UseCase(name: 'Playground', type: DayHeader)
Widget buildDayHeaderPlayground(BuildContext context) {
  final states = [
    for (final shop in _shops)
      context.knobs.object.dropdown(
        label: shop.name,
        options: Coverage.values,
        labelBuilder: (coverage) => coverage.name,
      ),
  ];
  final width = context.knobs.double.slider(
    label: 'Width',
    initialValue: 160,
    min: 80,
    max: 240,
  );

  return SizedBox(
    width: width,
    child: DayHeader(date: DateTime(2026, 12, 15), coverage: _coverage(states)),
  );
}

/// A whole week side by side, with every state: closed Monday, a gap on
/// Thursday, one shop closed on Saturday.
@widgetbook.UseCase(name: 'A week', type: DayHeader)
Widget buildDayHeaderWeek(BuildContext context) {
  const covered = Coverage.covered;
  final week = [
    _coverage([Coverage.closed, Coverage.closed, Coverage.closed]),
    _coverage([covered, covered, covered]),
    _coverage([covered, covered, covered]),
    _coverage([covered, covered, Coverage.gap]),
    _coverage([covered, covered, covered]),
    _coverage([covered, Coverage.closed, covered]),
    _coverage([Coverage.gap, Coverage.gap, covered]),
  ];

  // Each day after the first gets a line on its left, like the grid will
  // draw. (A VerticalDivider would need IntrinsicHeight, which the hour
  // ticks' LayoutBuilder does not support.)
  final line = BorderSide(color: Theme.of(context).colorScheme.outlineVariant);

  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final (i, coverage) in week.indexed)
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: i == 0 ? null : Border(left: line),
            ),
            child: DayHeader(
              date: DateTime(2026, 12, 14 + i),
              coverage: coverage,
            ),
          ),
        ),
    ],
  );
}

@widgetbook.UseCase(name: 'Narrow, two gaps', type: DayHeader)
Widget buildDayHeaderNarrow(BuildContext context) {
  return SizedBox(
    width: 100,
    child: DayHeader(
      date: DateTime(2026, 12, 17),
      coverage: _coverage([Coverage.gap, Coverage.gap, Coverage.covered]),
    ),
  );
}
