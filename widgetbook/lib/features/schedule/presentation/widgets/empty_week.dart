import 'package:flutter/material.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/empty_week.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

@widgetbook.UseCase(name: 'Playground', type: EmptyWeek)
Widget buildEmptyWeekPlayground(BuildContext context) {
  final canCopy = context.knobs.boolean(
    label: 'Last week has shifts',
    initialValue: true,
  );

  return EmptyWeek(
    weekStart: DateTime(2026, 12, 21),
    onNewShift: () {},
    onCopyLastWeek: canCopy ? () {} : null,
  );
}

@widgetbook.UseCase(name: 'First week of a year', type: EmptyWeek)
Widget buildEmptyWeekNewYear(BuildContext context) {
  return EmptyWeek(
    weekStart: DateTime(2027, 1, 4),
    onNewShift: () {},
    onCopyLastWeek: () {},
  );
}
