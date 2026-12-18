import 'package:flutter/material.dart';
import 'package:shift_planner/core/utils/dates.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_header.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

@widgetbook.UseCase(name: 'Interactive', type: WeekHeader)
Widget buildWeekHeaderInteractive(BuildContext context) =>
    const _InteractiveWeekHeader();

@widgetbook.UseCase(name: 'Across two months', type: WeekHeader)
Widget buildWeekHeaderAcrossMonths(BuildContext context) => WeekHeader(
  weekStart: DateTime(2026, 11, 30),
  onPrevious: () {},
  onNext: () {},
);

@widgetbook.UseCase(name: 'Across a new year (week 53)', type: WeekHeader)
Widget buildWeekHeaderAcrossYears(BuildContext context) => WeekHeader(
  weekStart: DateTime(2026, 12, 28),
  onPrevious: () {},
  onNext: () {},
);

/// Keeps its own week, so the arrows work in Widgetbook without Riverpod.
class _InteractiveWeekHeader extends StatefulWidget {
  const new({super.key});

  @override
  State<_InteractiveWeekHeader> createState() => _InteractiveWeekHeaderState();
}

class _InteractiveWeekHeaderState extends State<_InteractiveWeekHeader> {
  DateTime _week = mondayOf(DateTime(2026, 12, 16));

  void _move(int days) => setState(
    () => _week = DateTime(_week.year, _week.month, _week.day + days),
  );

  @override
  Widget build(BuildContext context) {
    return WeekHeader(
      weekStart: _week,
      onPrevious: () => _move(-7),
      onNext: () => _move(7),
    );
  }
}
