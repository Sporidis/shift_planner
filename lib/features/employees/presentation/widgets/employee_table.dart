import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/core/theme/motion.dart';
import 'package:shift_planner/core/utils/hours.dart';
import 'package:shift_planner/core/widgets/appear_in.dart';
import 'package:shift_planner/core/widgets/line_below.dart';
import 'package:shift_planner/core/widgets/location_group_header.dart';
import 'package:shift_planner/core/widgets/person_avatar.dart';
import 'package:shift_planner/core/widgets/person_badge.dart';
import 'package:shift_planner/core/widgets/skeleton.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/presentation/employee_labels.dart';
import 'package:shift_planner/features/employees/presentation/staff.dart';

/// [people] in a table, under their home location: name, job, contract
/// and the hours planned this week, and for the archived a Restore button.
/// Tapping an active person edits them, as the line under the table says.
/// Scrolls sideways on narrow screens rather than squeezing the columns.
class EmployeeTable extends StatelessWidget {
  const new({
    required this.staff,
    required this.people,
    required this.list,
    required this.week,
    required this.onEdit,
    required this.onRestore,
    super.key,
  });

  /// Below this the columns get too narrow to read.
  static const minWidth = 760.0;

  final Staff staff;

  /// Who to list: everyone active, or everyone archived.
  final List<Person> people;
  final StaffList list;

  /// The ISO number of the week the hours are for.
  final int week;
  final void Function(Person person) onEdit;
  final void Function(Person person) onRestore;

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
              _HeadingRow(week: week, hasActions: list == StaffList.archived),
              Expanded(
                // Every row built at once, not lazily like a ListView: a
                // lazy row is built again when it scrolls back into view,
                // and would come in again. A bakery's staff fits easily.
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ..._rows(),
                      if (people.isEmpty) const _NoneArchived(),
                      if (list == StaffList.active) const _TableHint(),
                    ],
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
  List<Widget> _rows() {
    final rows = <Widget>[];
    for (final (location, groupPeople) in staff.groupsOf(people)) {
      rows.add(
        AppearIn(
          key: ValueKey('group-${location.id}-${list.name}'),
          index: rows.length,
          child: LineBelow(
            child: LocationGroupHeader(
              name: location.name,
              color: location.color,
              peopleCount: groupPeople.length,
              // The lead is someone active: not news here.
              leadName: list == StaffList.active
                  ? staff.peopleById[location.personInChargeId]?.firstName
                  : null,
            ),
          ),
        ),
      );
      for (final person in groupPeople) {
        rows.add(
          AppearIn(
            key: ValueKey('row-${person.id}'),
            index: rows.length,
            child: LineBelow(
              child: _EmployeeRow(
                key: ValueKey('employee-${person.id}'),
                person: person,
                leadColor: staff.leads(person) ? location.color : null,
                onEdit: person.isActive ? () => onEdit(person) : null,
                hours: _WeekHours(
                  scheduled: staff.hoursOf(person),
                  contract: person.contractHours,
                  color: location.color,
                  // Grows once the row is in, not while it comes in.
                  growAfter: AppearIn.inAfter(rows.length),
                ),
                action: person.isActive
                    ? null
                    : TextButton(
                        onPressed: () => onRestore(person),
                        // The theme's own size and padding: a squeezed
                        // compact button cut the text.
                        child: const Text('Restore'),
                      ),
              ),
            ),
          ),
        );
      }
    }
    return rows;
  }
}

/// The table's shape while the people load: the heading, a location and
/// a few rows of grey blocks, in the table's own columns.
class EmployeeTableSkeleton extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    // Cut off at the bottom of a short window, not overflowing.
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Shimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Where the title and the tabs go.
            const SizedBox(
              height: 52,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpace.s5),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SkeletonBlock(width: 140, height: 12),
                ),
              ),
            ),
            const LineBelow(
              child: SizedBox(
                height: 34,
                child: _Columns(
                  name: _SkeletonCell(SkeletonBlock(width: 48)),
                  job: _SkeletonCell(SkeletonBlock(width: 32)),
                  contract: _SkeletonCell(SkeletonBlock(width: 48)),
                  week: _SkeletonCell(SkeletonBlock(width: 120)),
                ),
              ),
            ),
            const LineBelow(
              child: SizedBox(
                height: 36,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSpace.s5),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SkeletonBlock(width: 120),
                  ),
                ),
              ),
            ),
            for (var row = 0; row < 6; row++)
              const LineBelow(
                child: SizedBox(
                  height: 52,
                  child: _Columns(
                    name: _SkeletonCell(
                      Row(
                        spacing: AppSpace.s2,
                        children: [
                          SkeletonBlock.circle(size: 26),
                          // Shorter on a narrow screen, not past its column.
                          Flexible(child: SkeletonBlock(width: 110)),
                        ],
                      ),
                    ),
                    job: _SkeletonCell(SkeletonBlock(width: 40)),
                    contract: _SkeletonCell(SkeletonBlock(width: 56)),
                    week: _SkeletonCell(SkeletonBlock(width: 160, height: 6)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A skeleton block at the start of its column, centred in the row.
class _SkeletonCell extends StatelessWidget {
  const new(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Align(alignment: Alignment.centerLeft, child: child);
}

/// The table's columns, in one place: the heading and every row use it,
/// so they line up.
class _Columns extends StatelessWidget {
  const new({
    required this.name,
    required this.job,
    required this.contract,
    required this.week,
    this.action,
  });

  final Widget name;
  final Widget job;
  final Widget contract;
  final Widget week;

  /// A button at the end, like Restore. Only the archived list has this
  /// column, so the active list keeps its full width.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s5),
      child: Row(
        children: [
          Expanded(flex: 17, child: name),
          Expanded(flex: 8, child: job),
          Expanded(flex: 8, child: contract),
          Expanded(flex: 14, child: week),
          if (action case final action?)
            SizedBox(
              width: 96,
              child: Align(alignment: Alignment.centerRight, child: action),
            ),
        ],
      ),
    );
  }
}

/// "Name · Job · Contract · Scheduled in week 50".
class _HeadingRow extends StatelessWidget {
  const new({required this.week, required this.hasActions});

  final int week;

  /// Whether the rows have a button at the end: the heading keeps that
  /// room empty, so its columns line up with theirs.
  final bool hasActions;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: AppTokens.of(context).faint);

    return LineBelow(
      child: SizedBox(
        height: 34,
        child: _Columns(
          name: Text('Name', style: style),
          job: Text('Job', style: style),
          contract: Text('Contract', style: style),
          week: Text('Scheduled in week $week', style: style),
          action: hasActions ? const SizedBox.shrink() : null,
        ),
      ),
    );
  }
}

/// One person: avatar, name and badges, job, contract, hours this week,
/// and an [action] at the end, if any. Tapping the row edits them, when
/// [onEdit] is given.
class _EmployeeRow extends StatelessWidget {
  const new({
    required this.person,
    required this.leadColor,
    required this.onEdit,
    required this.hours,
    this.action,
    super.key,
  });

  final Person person;

  /// The color of the location they lead; `null` when they lead none.
  final LocationColor? leadColor;

  /// `null` for someone archived: they are restored, not edited.
  final VoidCallback? onEdit;

  /// The hours planned this week.
  final Widget hours;

  /// A button at the end, like Restore.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final leadColor = this.leadColor;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    // A screen reader hears what tapping does; sighted users get the line
    // under the table, and the row lighting up under the pointer.
    return Semantics(
      button: onEdit != null,
      hint: onEdit == null ? null : 'Edit ${person.firstName}',
      child: InkWell(
        onTap: onEdit,
        // The row lights up softly, not in a blink.
        hoverDuration: AppMotion.fast,
        child: SizedBox(
          height: 52,
          child: _Columns(
            name: Row(
              spacing: AppSpace.s2,
              children: [
                PersonAvatar(
                  name: person.fullName,
                  leadColor: leadColor,
                  size: 26,
                ),
                Flexible(
                  child: Text(
                    person.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (leadColor != null) PersonBadge.lead(color: leadColor),
                if (person.isStudent) const PersonBadge.student(),
              ],
            ),
            job: Text(jobLabel(person.jobFunction), style: muted),
            contract: Text(
              '${hoursLabel(person.contractHours)} h / week',
              style: muted,
            ),
            week: hours,
            action: action,
          ),
        ),
      ),
    );
  }
}

/// A bar for the hours planned this week against the contract, and
/// "16 / 24 h". Over the contract: the bar orange and the hours bold, so it
/// stands out without reading every number.
class _WeekHours extends StatelessWidget {
  const new({
    required this.scheduled,
    required this.contract,
    required this.color,
    this.growAfter = Duration.zero,
  });

  /// `null` while the week loads.
  final double? scheduled;
  final double contract;

  /// The home location's color, for the bar.
  final LocationColor color;

  /// How long the bar waits before it first grows.
  final Duration growAfter;

  @override
  Widget build(BuildContext context) {
    final scheduled = this.scheduled;
    final tokens = AppTokens.of(context);
    final colors = Theme.of(context).colorScheme;
    final small = Theme.of(context).textTheme.bodySmall
        ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

    if (scheduled == null) {
      return Text('–', style: small?.copyWith(color: colors.onSurfaceVariant));
    }
    final isOver = scheduled > contract;

    return Padding(
      padding: const EdgeInsets.only(right: AppSpace.s6),
      child: Row(
        spacing: AppSpace.s3,
        children: [
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: _GrowingBar(
                fraction: (scheduled / contract).clamp(0, 1),
                color: isOver ? tokens.warn : tokens.location(color).dot,
                growAfter: growAfter,
              ),
            ),
          ),
          Text(
            '${hoursLabel(scheduled)} / ${hoursLabel(contract)} h',
            style: isOver
                ? small?.copyWith(
                    color: tokens.warnText,
                    fontWeight: FontWeight.w600,
                  )
                : small?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// A thin bar filled to [fraction]. The first time it shows it grows from
/// empty, after [growAfter]; when [fraction] changes later it grows or
/// shrinks from where it is, at once. With less motion it is just filled.
class _GrowingBar extends StatefulWidget {
  const new({
    required this.fraction,
    required this.color,
    required this.growAfter,
  });

  final double fraction;
  final Color color;
  final Duration growAfter;

  @override
  State<_GrowingBar> createState() => _GrowingBarState();
}

class _GrowingBarState extends State<_GrowingBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);

  double _from = 0;
  late double _to = widget.fraction;

  /// The part of the controller's run that moves the bar: after the wait,
  /// the first time.
  Curve _curve = AppMotion.curve;

  bool _hasStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Here, not in initState: that may not read the MediaQuery yet.
    if (_hasStarted) return;
    _hasStarted = true;

    final total = widget.growAfter + AppMotion.slow;
    _curve = Interval(
      widget.growAfter.inMicroseconds / total.inMicroseconds,
      1,
      curve: AppMotion.curve,
    );
    _run(total);
  }

  @override
  void didUpdateWidget(_GrowingBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.fraction == _to) return;

    // From where it is now, without waiting.
    _from = _fraction;
    _to = widget.fraction;
    _curve = AppMotion.curve;
    _run(AppMotion.slow);
  }

  void _run(Duration duration) {
    if (context.reducesMotion) {
      _controller.value = 1;
      return;
    }
    _controller
      ..duration = duration
      ..forward(from: 0);
  }

  double get _fraction =>
      _from + (_to - _from) * _curve.transform(_controller.value);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => LinearProgressIndicator(
          value: _fraction,
          minHeight: 6,
          backgroundColor: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest,
          color: widget.color,
        ),
      ),
    );
  }
}

/// Nobody was archived: says so, and what archiving does.
class _NoneArchived extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    // Under the table's heading, as the design has it.
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s5,
        vertical: AppSpace.s8 + AppSpace.s4,
      ),
      child: Text(
        'No archived employees. Archiving keeps past shifts but removes '
        'someone from new weeks.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}

/// The line under the table: how to edit someone, since the rows have no
/// button of their own.
class _TableHint extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s5,
        vertical: AppSpace.s4,
      ),
      child: Text(
        'Click a name to edit that person.',
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}
