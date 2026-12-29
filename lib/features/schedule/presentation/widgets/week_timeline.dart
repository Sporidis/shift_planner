import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/widgets/appear_in.dart';
import 'package:shift_planner/core/widgets/line_below.dart';
import 'package:shift_planner/core/widgets/location_group_header.dart';
import 'package:shift_planner/core/widgets/skeleton.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/presentation/employee_labels.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_labels.dart';
import 'package:shift_planner/features/schedule/presentation/week_grid.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/day_cell.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/day_header.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/flash_highlight.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/person_cell.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_bar.dart';

/// An issue to point out in the timeline, from the issues panel: its
/// shift, or its day for a coverage gap, or its person's row for a problem
/// with the whole week.
///
/// [round] goes up with every tap, so the same issue tapped twice flashes
/// twice.
@immutable
final class TimelineFocus {
  const new(this.issue, {required this.round});

  final RuleViolation issue;
  final int round;

  Key get _flashKey => ValueKey(round);

  /// The color it flashes in: the same as the issue's icon in the panel,
  /// red for what must be fixed, orange for a warning.
  Color _flashColor(BuildContext context) => switch (issue.severity) {
    Severity.block => Theme.of(context).colorScheme.error,
    Severity.warn => AppTokens.of(context).warn,
  };

  /// Whether it points at [shift].
  bool isOnShift(Shift shift) => issue.shiftId == shift.id;

  /// Whether it points at the day [date] itself, not a shift on it.
  bool isOnDay(DateTime date) => issue.shiftId == null && issue.date == date;

  /// The day whose column to band in [group]'s rows: a day's problem, like
  /// a coverage gap, in that group's shop. `null` for anything else.
  DateTime? dayToBandIn(GridGroup group) {
    final date = issue.date;
    if (issue.shiftId != null || date == null) return null;
    final locationId = issue.locationId;
    return locationId == null || locationId == group.location.id ? date : null;
  }

  /// Whether it points at something in [row]: one of its shifts, or the
  /// person's whole week.
  bool isInRow(GridRow row) =>
      isOnPerson(row.person) ||
      row.days.any((cell) => cell.shifts.any(isOnShift));

  /// Whether it points at [person]'s whole week.
  bool isOnPerson(Person person) =>
      issue.shiftId == null &&
      issue.date == null &&
      issue.personId == person.id;
}

/// The week as a grid: a column of people, then one column per day, grouped
/// by home location. The day headers stay on top while the rows scroll.
///
/// Only lays out what [grid] already worked out; taps are reported through
/// [onShiftTap] and [onAddShift], and [focus] points one issue out.
class WeekTimeline extends StatelessWidget {
  const new({
    required this.grid,
    this.onShiftTap,
    this.onAddShift,
    this.focus,
    super.key,
  });

  /// The first column, with the people.
  static const personColumnWidth = 252.0;

  /// Below this the days get too narrow to read: the grid scrolls sideways.
  static const minWidth = 1000.0;

  final WeekGrid grid;

  final void Function(Shift shift)? onShiftTap;

  /// `null`: the free days show no +.
  final void Function(Person person, DateTime day)? onAddShift;

  /// The issue to point out, if any.
  final TimelineFocus? focus;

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
              LineBelow(
                child: _HeaderRow(grid: grid, focus: focus),
              ),
              Expanded(
                // Every row built at once, not lazily like a ListView: an
                // issue can then always scroll to its shift. A bakery's staff
                // fits easily.
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _rows(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Each location's header, then its people, coming in one after another
  /// the first time they show.
  List<Widget> _rows(BuildContext context) {
    final rows = <Widget>[];
    for (final group in grid.groups) {
      rows.add(
        AppearIn(
          key: ValueKey('group-${group.location.id}'),
          index: rows.length,
          child: LineBelow(
            child: LocationGroupHeader(
              name: group.location.name,
              color: group.location.color,
              peopleCount: group.rows.length,
              leadName: group.leadName,
            ),
          ),
        ),
      );
      for (final row in group.rows) {
        rows.add(
          AppearIn(
            key: ValueKey('row-${row.person.id}'),
            index: rows.length,
            child: LineBelow(
              child: _flashIfFocused(
                context,
                row,
                _PersonRow(
                  grid: grid,
                  row: row,
                  onShiftTap: onShiftTap,
                  onAddShift: onAddShift,
                  focus: focus,
                  bandedDay: focus?.dayToBandIn(group),
                ),
              ),
            ),
          ),
        );
      }
    }
    return rows;
  }

  /// [rowWidget] with a soft band behind it when the focus is in [row]:
  /// the eye finds the row first, then the spot in it.
  Widget _flashIfFocused(BuildContext context, GridRow row, Widget rowWidget) =>
      switch (focus) {
        final focus? when focus.isInRow(row) => FlashHighlight(
          key: focus._flashKey,
          color: focus._flashColor(context),
          style: FlashStyle.band,
          child: rowWidget,
        ),
        _ => rowWidget,
      };
}

/// "11 people", then the seven day headers.
class _HeaderRow extends StatelessWidget {
  const new({required this.grid, required this.focus});

  final WeekGrid grid;
  final TimelineFocus? focus;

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
          switch (focus) {
            final focus? when focus.isOnDay(day.date) => FlashHighlight(
              key: focus._flashKey,
              color: focus._flashColor(context),
              // Fills its column: popped in place, the next day would cover
              // it. Lifted to the top layer instead.
              style: FlashStyle.lifted,
              child: DayHeader(date: day.date, coverage: day.coverage),
            ),
            _ => DayHeader(date: day.date, coverage: day.coverage),
          },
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
    required this.focus,
    required this.bandedDay,
  });

  final WeekGrid grid;
  final GridRow row;
  final void Function(Shift shift)? onShiftTap;
  final void Function(Person person, DateTime day)? onAddShift;
  final TimelineFocus? focus;

  /// The day whose cell gets a soft band: together with the same cell in
  /// the rows above and below, the whole column of a day's problem lights
  /// up.
  final DateTime? bandedDay;

  @override
  Widget build(BuildContext context) {
    final person = row.person;
    final onAddShift = this.onAddShift;

    return _Columns(
      first: switch (focus) {
        final focus? when focus.isOnPerson(person) => FlashHighlight(
          key: focus._flashKey,
          color: focus._flashColor(context),
          // At the grid's left edge: popped in place, it would be cut off.
          style: FlashStyle.lifted,
          child: _personCell(person),
        ),
        _ => _personCell(person),
      },
      days: [
        for (final (i, cell) in row.days.indexed)
          _bandIfFocused(
            context,
            grid.days[i].date,
            DayCell(
              day: grid.days[i].date,
              shifts: [
                for (final shift in cell.shifts) _barOf(context, shift, cell),
              ],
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
          ),
      ],
    );
  }

  /// [cell] with a soft band behind it when its [day] is [bandedDay].
  Widget _bandIfFocused(BuildContext context, DateTime day, Widget cell) =>
      switch (focus) {
        final focus? when day == bandedDay => FlashHighlight(
          key: focus._flashKey,
          style: FlashStyle.band,
          color: focus._flashColor(context),
          child: cell,
        ),
        _ => cell,
      };

  PersonCell _personCell(Person person) => PersonCell(
    name: person.isActive ? person.fullName : '${person.fullName} (archived)',
    jobLabel: jobLabel(person.jobFunction),
    scheduled: row.scheduledHours,
    contract: person.contractHours,
    leadColor: row.leadColor,
    isStudent: person.isStudent,
  );

  ShiftBar _barOf(BuildContext context, Shift shift, GridCell cell) {
    // The database's foreign key makes sure the location exists.
    final location = grid.locations[shift.locationId]!;
    final onShiftTap = this.onShiftTap;

    return ShiftBar(
      // Follows the shift, so only a new one fades in.
      key: ValueKey('shift-${shift.id}'),
      start: shift.start,
      end: shift.end,
      color: location.color,
      locationName: location.name,
      warnings: cell.warnings[shift.id] ?? const [],
      onTap: onShiftTap == null ? null : () => onShiftTap(shift),
      flashKey: switch (focus) {
        final focus? when focus.isOnShift(shift) => focus._flashKey,
        _ => null,
      },
      flashColor: focus?._flashColor(context),
    );
  }
}

/// The timeline's shape while the week loads: the header, two locations
/// and their people, with a few grey bars where shifts go.
class WeekTimelineSkeleton extends StatelessWidget {
  const new({super.key});

  /// Which days of each row get a bar: a made-up week that looks planned.
  static const _plannedDays = [
    {0, 1, 3, 4},
    {1, 2, 4, 5},
    {0, 2, 3, 6},
    {3, 4, 5, 6},
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        child: SizedBox(
          width: math.max(constraints.maxWidth, WeekTimeline.minWidth),
          // Cut off at the bottom of a short window, not overflowing.
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Shimmer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LineBelow(
                    child: SizedBox(
                      height: 56,
                      child: _Columns(
                        alignment: CrossAxisAlignment.center,
                        first: const _SkeletonPadding(SkeletonBlock(width: 72)),
                        days: [
                          for (var day = 0; day < DateTime.daysPerWeek; day++)
                            const _SkeletonPadding(SkeletonBlock(width: 48)),
                        ],
                      ),
                    ),
                  ),
                  for (var group = 0; group < 2; group++) ...[
                    const LineBelow(
                      child: SizedBox(
                        height: 36,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _SkeletonPadding(SkeletonBlock(width: 120)),
                        ),
                      ),
                    ),
                    for (final planned in _plannedDays)
                      LineBelow(
                        child: SizedBox(
                          height: 56,
                          child: _Columns(
                            alignment: CrossAxisAlignment.center,
                            first: const _SkeletonPadding(
                              Row(
                                spacing: AppSpace.s2,
                                children: [
                                  SkeletonBlock.circle(size: 26),
                                  SkeletonBlock(width: 96),
                                ],
                              ),
                            ),
                            days: [
                              for (
                                var day = 0;
                                day < DateTime.daysPerWeek;
                                day++
                              )
                                if (planned.contains(day))
                                  const _SkeletonPadding(
                                    SkeletonBlock(
                                      height: 24,
                                      radius: AppRadius.lg,
                                    ),
                                  )
                                else
                                  const SizedBox(),
                            ],
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A skeleton block with the room real content has around it.
class _SkeletonPadding extends StatelessWidget {
  const new(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
      child: Align(alignment: Alignment.centerLeft, child: child),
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

/// The thin line between the grid's rows and columns.
BorderSide _gridLine(BuildContext context) =>
    BorderSide(color: Theme.of(context).colorScheme.outlineVariant);
