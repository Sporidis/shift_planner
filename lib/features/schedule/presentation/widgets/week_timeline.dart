import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_labels.dart';
import 'package:shift_planner/features/schedule/presentation/week_grid.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/day_cell.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/day_header.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/location_group_header.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/person_cell.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_bar.dart';

/// The week as a grid: a column of people, then one column per day, grouped
/// by home location. The day headers stay on top while the rows scroll.
///
/// Only lays out what [grid] already worked out; taps are reported through
/// [onShiftTap] and [onAddShift].
class WeekTimeline extends StatelessWidget {
  const new({required this.grid, this.onShiftTap, this.onAddShift, super.key});

  /// The first column, with the people.
  static const personColumnWidth = 252.0;

  /// Below this the days get too narrow to read: the grid scrolls sideways.
  static const minWidth = 1000.0;

  final WeekGrid grid;

  final void Function(Shift shift)? onShiftTap;

  /// `null`: the free days show no +.
  final void Function(Person person, DateTime day)? onAddShift;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: math.max(constraints.maxWidth, minWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _LineBelow(child: _HeaderRow(grid: grid)),
              Expanded(
                child: ListView(
                  children: [
                    for (final group in grid.groups) ...[
                      _LineBelow(
                        child: LocationGroupHeader(
                          name: group.location.name,
                          color: group.location.color,
                          peopleCount: group.rows.length,
                          leadName: group.leadName,
                        ),
                      ),
                      for (final row in group.rows)
                        _LineBelow(
                          child: _PersonRow(
                            grid: grid,
                            row: row,
                            onShiftTap: onShiftTap,
                            onAddShift: onAddShift,
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "11 people", then the seven day headers.
class _HeaderRow extends StatelessWidget {
  const new({required this.grid});

  final WeekGrid grid;

  @override
  Widget build(BuildContext context) {
    final count = grid.groups.fold(0, (sum, group) => sum + group.rows.length);

    return _Columns(
      alignment: CrossAxisAlignment.end,
      first: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s5,
          AppSpace.s2,
          AppSpace.s3,
          AppSpace.s2,
        ),
        child: Text(
          '$count ${count == 1 ? 'person' : 'people'}',
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: AppTokens.of(context).faint),
        ),
      ),
      days: [
        for (final day in grid.days)
          DayHeader(date: day.date, coverage: day.coverage),
      ],
    );
  }
}

/// One person: who they are, then their seven days.
class _PersonRow extends StatelessWidget {
  const new({
    required this.grid,
    required this.row,
    required this.onShiftTap,
    required this.onAddShift,
  });

  final WeekGrid grid;
  final GridRow row;
  final void Function(Shift shift)? onShiftTap;
  final void Function(Person person, DateTime day)? onAddShift;

  @override
  Widget build(BuildContext context) {
    final person = row.person;
    final onAddShift = this.onAddShift;

    return _Columns(
      first: PersonCell(
        name: person.isActive
            ? person.fullName
            : '${person.fullName} (archived)',
        jobLabel: jobLabel(person.jobFunction),
        scheduled: row.scheduledHours,
        contract: person.contractHours,
        leadColor: row.leadColor,
        isStudent: person.isStudent,
      ),
      days: [
        for (final (i, cell) in row.days.indexed)
          DayCell(
            day: grid.days[i].date,
            shifts: [for (final shift in cell.shifts) _barOf(shift, cell)],
            absenceLabel: switch (cell.absence) {
              final absence? => absenceLabel(absence.type),
              null => null,
            },
            onAdd: onAddShift == null
                ? null
                : () => onAddShift(person, grid.days[i].date),
            addLabel:
                'Add shift for ${person.firstName} on '
                '${DateFormat.EEEE().format(grid.days[i].date)}',
          ),
      ],
    );
  }

  ShiftBar _barOf(Shift shift, GridCell cell) {
    // The database's foreign key makes sure the location exists.
    final location = grid.locations[shift.locationId]!;
    final onShiftTap = this.onShiftTap;

    return ShiftBar(
      start: shift.start,
      end: shift.end,
      color: location.color,
      locationName: location.name,
      warnings: [
        for (final violation
            in cell.violations[shift.id] ?? const <RuleViolation>[])
          ruleMessage(violation.rule),
      ],
      onTap: onShiftTap == null ? null : () => onShiftTap(shift),
    );
  }
}

/// The first column, then seven equal day columns with a line between
/// them. The header and every row use it, so their columns line up.
class _Columns extends StatelessWidget {
  const new({
    required this.first,
    required this.days,
    this.alignment = CrossAxisAlignment.start,
  });

  final Widget first;
  final List<Widget> days;

  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final line = _gridLine(context);

    return Row(
      crossAxisAlignment: alignment,
      children: [
        SizedBox(width: WeekTimeline.personColumnWidth, child: first),
        for (final day in days)
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(border: Border(left: line)),
              child: day,
            ),
          ),
      ],
    );
  }
}

/// [child] with the grid's line under it.
class _LineBelow extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(border: Border(bottom: _gridLine(context))),
      child: child,
    );
  }
}

/// The thin line between the grid's rows and columns.
BorderSide _gridLine(BuildContext context) =>
    BorderSide(color: Theme.of(context).colorScheme.outlineVariant);
