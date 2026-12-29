import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/core/utils/dates.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/domain/use_cases/archive_employee.dart';
import 'package:shift_planner/features/employees/domain/use_cases/restore_employee.dart';
import 'package:shift_planner/features/employees/domain/use_cases/save_employee.dart';
import 'package:shift_planner/features/employees/presentation/employee_draft.dart';
import 'package:shift_planner/features/employees/presentation/providers/archive_employee_providers.dart';
import 'package:shift_planner/features/employees/presentation/providers/people_providers.dart';
import 'package:shift_planner/features/employees/presentation/providers/save_employee_provider.dart';
import 'package:shift_planner/features/employees/presentation/widgets/employee_dialog.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/presentation/providers/location_providers.dart';
import 'package:shift_planner/features/schedule/presentation/providers/selected_week_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_grid_provider.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_labels.dart';
import 'package:shift_planner/features/schedule/presentation/week_grid.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/location_group_header.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/person_avatar.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/person_badge.dart';

/// Everyone who works here, by home location, with a way to add someone
/// and to edit anyone.
///
/// New and changed people show up at once, here and in the timeline: both
/// watch the same streams from the database.
class EmployeesPage extends ConsumerWidget {
  const new({super.key});

  static const newEmployeeKey = Key('employees-new');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final people = ref.watch(allPeopleProvider);
    final locations = ref.watch(locationsProvider);

    if (people.hasError || locations.hasError) {
      return _LoadError(
        onRetry: () => ref
          ..invalidate(allPeopleProvider)
          ..invalidate(locationsProvider),
      );
    }
    final peopleValue = people.value;
    final locationsValue = locations.value;
    if (peopleValue == null || locationsValue == null) {
      return const Center(child: CircularProgressIndicator());
    }

    // The hours planned in the week the schedule shows, by person. Missing
    // while that week loads: the column then shows a dash.
    final weekGrid = ref.watch(weekGridProvider).value;
    final staff = _Staff(
      peopleValue,
      locationsValue,
      scheduledHours: {
        for (final group in weekGrid?.groups ?? const <GridGroup>[])
          for (final row in group.rows) row.person.id: row.scheduledHours,
      },
    );
    final week = isoWeekOf(ref.watch(selectedWeekProvider));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(
          count: staff.active.length,
          onNew: () => _open(context, ref, staff, staff.newEmployee()),
        ),
        Expanded(
          child: staff.active.isEmpty
              ? _NoEmployees(
                  onNew: () => _open(context, ref, staff, staff.newEmployee()),
                )
              : _EmployeeTable(
                  staff: staff,
                  week: week,
                  onEdit: (person) =>
                      _open(context, ref, staff, staff.draftOf(person)),
                ),
        ),
      ],
    );
  }

  /// Opens the employee dialog for [draft], does what the manager chose
  /// there, and says how that went.
  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    _Staff staff,
    EmployeeDraft draft,
  ) async {
    // Taken before the wait: the page may be rebuilt meanwhile.
    final messenger = ScaffoldMessenger.of(context);

    final choice = await showEmployeeDialog(
      context,
      draft: draft,
      locations: staff.locationsById,
      people: staff.peopleById,
    );
    switch (choice) {
      case null:
        return;
      case SaveEmployeeChoice(draft: final filledIn):
        await _save(messenger, ref, staff, filledIn);
      case ArchiveEmployeeChoice(:final personId):
        final person = staff.peopleById[personId];
        if (person != null) await _archive(messenger, ref, staff, person);
    }
  }

  /// Saves [filledIn] and says so.
  Future<void> _save(
    ScaffoldMessengerState messenger,
    WidgetRef ref,
    _Staff staff,
    EmployeeDraft filledIn,
  ) async {
    final person = filledIn.toPerson();
    if (person == null) return;

    final result = await ref.read(saveEmployeeProvider)(
      SaveEmployeeInput(
        person,
        isNew: filledIn.isNew,
        makeLead: filledIn.isLead,
        locations: staff.locations,
      ),
    );
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          Ok() when filledIn.isNew => 'Added ${person.fullName}.',
          Ok() => 'Saved ${person.fullName}.',
          Err() => "${person.fullName} couldn't be saved. Try again.",
        }),
      ),
    );
  }

  /// Archives [person] right away, with an Undo in the snack bar instead of
  /// an "Are you sure?" first, like deleting a shift.
  Future<void> _archive(
    ScaffoldMessengerState messenger,
    WidgetRef ref,
    _Staff staff,
    Person person,
  ) async {
    final result = await ref.read(archiveEmployeeProvider)(
      ArchiveEmployeeInput(person, locations: staff.locations),
    );
    final archived = switch (result) {
      Ok(:final value) => value,
      Err() => null,
    };
    if (archived == null) {
      messenger.showSnackBar(
        SnackBar(content: Text("${person.fullName} couldn't be archived.")),
      );
      return;
    }

    // Read now, not when Undo is tapped: by then the page may be gone.
    final restoreEmployee = ref.read(restoreEmployeeProvider);
    messenger.showSnackBar(
      SnackBar(
        content: Text('Archived ${person.fullName}.'),
        action: SnackBarAction(
          label: 'Undo',
          // The locations as they are after archiving: what they led has no
          // lead now, so they get it back.
          onPressed: () => restoreEmployee(
            RestoreEmployeeInput(
              archived,
              locations: [
                for (final location in staff.locations)
                  if (archived.ledLocationIds.contains(location.id))
                    location.removeLead()
                  else
                    location,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The people and locations, looked up the ways the page needs them.
final class _Staff {
  new(this.people, this.locations, {required this.scheduledHours});

  final List<Person> people;
  final List<Location> locations;

  /// Hours planned in the shown week, by person id. Someone without
  /// shifts that week is missing: they have none.
  final Map<String, double> scheduledHours;

  late final Map<String, Person> peopleById = {
    for (final person in people) person.id: person,
  };

  late final Map<String, Location> locationsById = {
    for (final location in locations) location.id: location,
  };

  /// Who still works here. Archived people keep their past shifts, but are
  /// not listed (archiving is #22).
  late final List<Person> active = [
    for (final person in people)
      if (person.isActive) person,
  ];

  /// Shops by name, then the bakehouse, each with its active people: the
  /// lead first, then by name. A location nobody calls home is left out.
  late final List<(Location, List<Person>)> groups = [
    for (final location in locationsInOrder(locations))
      if (_peopleAt(location).isNotEmpty) (location, _peopleAt(location)),
  ];

  List<Person> _peopleAt(Location location) =>
      active.where((person) => person.homeLocationId == location.id).toList()
        ..sort((first, second) {
          if (leads(first) != leads(second)) return leads(first) ? -1 : 1;
          return first.fullName.compareTo(second.fullName);
        });

  /// Whether [person] leads their home location.
  bool leads(Person person) =>
      locationsById[person.homeLocationId]?.personInChargeId == person.id;

  /// An empty form, at home in the first shop.
  EmployeeDraft newEmployee() => EmployeeDraft(
    homeLocationId: locationsInOrder(locations).firstOrNull?.id ?? '',
  );

  /// The form for [person], to edit them.
  EmployeeDraft draftOf(Person person) =>
      EmployeeDraft.of(person, isLead: leads(person));
}

/// "Employees" and how many, and the button to add one.
class _Header extends StatelessWidget {
  const new({required this.count, required this.onNew});

  final int count;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s5),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        spacing: AppSpace.s3,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Employees',
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(
              '$count',
              style: text.bodyMedium?.copyWith(
                color: AppTokens.of(context).faint,
              ),
            ),
          ),
          // On a phone only the +: the words don't fit beside the title.
          if (MediaQuery.sizeOf(context).width >= AppBreakpoints.wide)
            FilledButton.icon(
              key: EmployeesPage.newEmployeeKey,
              onPressed: onNew,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New employee'),
            )
          else
            IconButton.filled(
              key: EmployeesPage.newEmployeeKey,
              tooltip: 'New employee',
              onPressed: onNew,
              icon: const Icon(Icons.add),
            ),
        ],
      ),
    );
  }
}

/// Every active person in a table, under their home location: name, job,
/// contract and hours planned this week. Tapping a row edits that person,
/// as the line under the table says. Scrolls sideways on narrow screens
/// rather than squeezing the columns.
class _EmployeeTable extends StatelessWidget {
  const new({required this.staff, required this.week, required this.onEdit});

  /// Below this the columns get too narrow to read.
  static const minWidth = 760.0;

  final _Staff staff;

  /// The ISO number of the week the hours are for.
  final int week;
  final void Function(Person person) onEdit;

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
              _HeadingRow(week: week),
              Expanded(
                child: ListView(
                  children: [
                    for (final (location, people) in staff.groups) ...[
                      _LineBelow(
                        child: LocationGroupHeader(
                          name: location.name,
                          color: location.color,
                          peopleCount: people.length,
                          leadName: staff
                              .peopleById[location.personInChargeId]
                              ?.firstName,
                        ),
                      ),
                      for (final person in people)
                        _LineBelow(
                          child: _EmployeeRow(
                            key: ValueKey('employee-${person.id}'),
                            person: person,
                            home: location,
                            leadColor: staff.leads(person)
                                ? location.color
                                : null,
                            scheduledHours: staff.scheduledHours[person.id],
                            onEdit: () => onEdit(person),
                          ),
                        ),
                    ],
                    const _TableHint(),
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

/// The table's columns, in one place: the heading and every row use it,
/// so they line up.
class _Columns extends StatelessWidget {
  const new({
    required this.name,
    required this.job,
    required this.contract,
    required this.week,
  });

  final Widget name;
  final Widget job;
  final Widget contract;
  final Widget week;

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
        ],
      ),
    );
  }
}

/// "Name · Job · Contract · Scheduled in week 50".
class _HeadingRow extends StatelessWidget {
  const new({required this.week});

  final int week;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: AppTokens.of(context).faint);

    return _LineBelow(
      child: SizedBox(
        height: 34,
        child: _Columns(
          name: Text('Name', style: style),
          job: Text('Job', style: style),
          contract: Text('Contract', style: style),
          week: Text('Scheduled in week $week', style: style),
        ),
      ),
    );
  }
}

/// One person: avatar, name and badges, job, contract and hours this week.
/// Tapping the row edits them.
class _EmployeeRow extends StatelessWidget {
  const new({
    required this.person,
    required this.home,
    required this.leadColor,
    required this.scheduledHours,
    required this.onEdit,
    super.key,
  });

  final Person person;
  final Location home;

  /// The color of the location they lead; `null` when they lead none.
  final LocationColor? leadColor;

  /// Planned this week; `null` while the week loads.
  final double? scheduledHours;
  final VoidCallback onEdit;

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
      button: true,
      hint: 'Edit ${person.firstName}',
      child: InkWell(
        onTap: onEdit,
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
            week: _WeekHours(
              scheduled: scheduledHours,
              contract: person.contractHours,
              color: home.color,
            ),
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
  });

  /// `null` while the week loads.
  final double? scheduled;
  final double contract;

  /// The home location's color, for the bar.
  final LocationColor color;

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
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: LinearProgressIndicator(
                  value: (scheduled / contract).clamp(0, 1),
                  minHeight: 6,
                  backgroundColor: colors.surfaceContainerHighest,
                  color: isOver ? tokens.warn : tokens.location(color).dot,
                ),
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

/// [child] with a thin line under it, like the timeline's rows.
class _LineBelow extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final line = Theme.of(context).colorScheme.outlineVariant;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: line)),
      ),
      child: child,
    );
  }
}

/// Nobody works here yet: says so, with the way to add someone.
class _NoEmployees extends StatelessWidget {
  const new({required this.onNew});

  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.s3,
          children: [
            Icon(
              Icons.people_outline,
              size: 40,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            Text('No employees yet', style: text.titleMedium),
            const Text('Add the people who work here, then plan their shifts.'),
            OutlinedButton(
              onPressed: onNew,
              child: const Text('Add an employee'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Says the employees could not be loaded, with a way to try again.
class _LoadError extends StatelessWidget {
  const new({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s3,
        children: [
          Text(
            "The employees couldn't be loaded.",
            style: Theme.of(context).textTheme.titleMedium,
          ),
          OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}
