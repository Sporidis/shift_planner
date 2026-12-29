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
/// and to edit anyone; and, on its own tab, who was archived, to restore
/// them.
///
/// New and changed people show up at once, here and in the timeline: both
/// watch the same streams from the database.
class EmployeesPage extends ConsumerStatefulWidget {
  const new({super.key});

  static const newEmployeeKey = Key('employees-new');

  @override
  ConsumerState<EmployeesPage> createState() => _EmployeesPageState();
}

/// Which people the page lists.
enum _StaffList { active, archived }

class _EmployeesPageState extends ConsumerState<EmployeesPage> {
  _StaffList _list = _StaffList.active;

  @override
  Widget build(BuildContext context) {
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
      scheduledHours: weekGrid == null
          ? null
          : {
              for (final group in weekGrid.groups)
                for (final row in group.rows) row.person.id: row.scheduledHours,
            },
    );
    final week = isoWeekOf(ref.watch(selectedWeekProvider));
    final listed = switch (_list) {
      _StaffList.active => staff.active,
      _StaffList.archived => staff.archived,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(
          activeCount: staff.active.length,
          archivedCount: staff.archived.length,
          list: _list,
          onListChanged: (list) => setState(() => _list = list),
          onNew: () => _open(staff, staff.newEmployee()),
        ),
        Expanded(
          child: listed.isEmpty && _list == _StaffList.active
              ? _NoEmployees(onNew: () => _open(staff, staff.newEmployee()))
              : _EmployeeTable(
                  staff: staff,
                  people: listed,
                  list: _list,
                  week: week,
                  onEdit: (person) => _open(staff, staff.draftOf(person)),
                  onRestore: (person) => _restore(staff, person),
                ),
        ),
      ],
    );
  }

  /// Opens the employee dialog for [draft], does what the manager chose
  /// there, and says how that went.
  Future<void> _open(_Staff staff, EmployeeDraft draft) async {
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
        await _save(messenger, staff, filledIn);
      case ArchiveEmployeeChoice(:final personId):
        final person = staff.peopleById[personId];
        if (person != null) await _archive(messenger, staff, person);
    }
  }

  /// Saves [filledIn] and says so.
  Future<void> _save(
    ScaffoldMessengerState messenger,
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

  /// Brings [person] back from the archived list. They come back without a
  /// lead: whoever leads their shop now stays.
  Future<void> _restore(_Staff staff, Person person) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref.read(restoreEmployeeProvider)(
      RestoreEmployeeInput(
        ArchivedEmployee(person, ledLocationIds: const []),
        locations: staff.locations,
      ),
    );
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          Ok() => '${person.fullName} is active again.',
          Err() => "${person.fullName} couldn't be restored. Try again.",
        }),
      ),
    );
  }
}

/// The people and locations, looked up the ways the page needs them.
final class _Staff {
  new(this.people, this.locations, {required this._scheduledHours});

  final List<Person> people;
  final List<Location> locations;

  /// Hours planned in the shown week, by person id; `null` while that week
  /// loads.
  final Map<String, double>? _scheduledHours;

  /// The hours [person] is planned in the shown week: 0 when they have no
  /// shifts in it, `null` while it loads.
  double? hoursOf(Person person) {
    final scheduledHours = _scheduledHours;
    return scheduledHours == null ? null : scheduledHours[person.id] ?? 0;
  }

  late final Map<String, Person> peopleById = {
    for (final person in people) person.id: person,
  };

  late final Map<String, Location> locationsById = {
    for (final location in locations) location.id: location,
  };

  /// Who still works here.
  late final List<Person> active = [
    for (final person in people)
      if (person.isActive) person,
  ];

  /// Who was archived: kept in old weeks, but no longer planned.
  late final List<Person> archived = [
    for (final person in people)
      if (!person.isActive) person,
  ];

  /// Shops by name, then the bakehouse, each with its people of [listed]:
  /// the lead first, then by name. A location none of them calls home is
  /// left out.
  List<(Location, List<Person>)> groupsOf(List<Person> listed) => [
    for (final location in locationsInOrder(locations))
      if (_peopleAt(location, listed) case final people when people.isNotEmpty)
        (location, people),
  ];

  List<Person> _peopleAt(Location location, List<Person> listed) =>
      listed.where((person) => person.homeLocationId == location.id).toList()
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

/// "Employees" and how many, the Active / Archived tabs, and the button to
/// add someone. On a phone the tabs go on a line of their own.
class _Header extends StatelessWidget {
  const new({
    required this.activeCount,
    required this.archivedCount,
    required this.list,
    required this.onListChanged,
    required this.onNew,
  });

  /// How many people are on each list: the title says how many are
  /// active, the tabs how many each.
  final int activeCount;
  final int archivedCount;
  final _StaffList list;
  final void Function(_StaffList list) onListChanged;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final isWide = MediaQuery.sizeOf(context).width >= AppBreakpoints.wide;
    final tabs = _ListTabs(
      selected: list,
      activeCount: activeCount,
      archivedCount: archivedCount,
      onSelected: onListChanged,
    );

    final titleRow = Row(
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
            '$activeCount active',
            style: text.bodyMedium?.copyWith(
              color: AppTokens.of(context).faint,
            ),
          ),
        ),
        if (isWide) tabs,
        // On a phone only the +: the words don't fit beside the title.
        if (isWide)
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
    );

    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s5,
        vertical: AppSpace.s2,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: isWide
          ? titleRow
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s2,
              children: [titleRow, tabs],
            ),
    );
  }
}

/// "Active 11" / "Archived 1", as in the design: a small grey track, with
/// the chosen one lifted out of it.
class _ListTabs extends StatelessWidget {
  const new({
    required this.selected,
    required this.activeCount,
    required this.archivedCount,
    required this.onSelected,
  });

  final _StaffList selected;
  final int activeCount;
  final int archivedCount;
  final void Function(_StaffList list) onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (list, label) in [
            (_StaffList.active, 'Active $activeCount'),
            (_StaffList.archived, 'Archived $archivedCount'),
          ])
            _ListTab(
              label: label,
              isSelected: list == selected,
              onTap: () => onSelected(list),
            ),
        ],
      ),
    );
  }
}

class _ListTab extends StatelessWidget {
  const new({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final shape = BorderRadius.circular(AppRadius.md);

    return Semantics(
      selected: isSelected,
      button: true,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.curve,
        decoration: BoxDecoration(
          color: isSelected ? colors.surface : null,
          borderRadius: shape,
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: colors.shadow.withValues(alpha: 0.12),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: shape,
          // 24 high and 10 to the sides, as in the design.
          child: Container(
            height: 24,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: isSelected ? colors.onSurface : colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [people] in a table, under their home location: name, job, contract
/// and the hours planned this week, and for the archived a Restore button.
/// Tapping an active person edits them, as the line under the table says.
/// Scrolls sideways on narrow screens rather than squeezing the columns.
class _EmployeeTable extends StatelessWidget {
  const new({
    required this.staff,
    required this.people,
    required this.list,
    required this.week,
    required this.onEdit,
    required this.onRestore,
  });

  /// Below this the columns get too narrow to read.
  static const minWidth = 760.0;

  final _Staff staff;

  /// Who to list: everyone active, or everyone archived.
  final List<Person> people;
  final _StaffList list;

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
              _HeadingRow(week: week, hasActions: list == _StaffList.archived),
              Expanded(
                child: ListView(
                  children: [
                    for (final (location, groupPeople) in staff.groupsOf(
                      people,
                    )) ...[
                      _LineBelow(
                        child: LocationGroupHeader(
                          name: location.name,
                          color: location.color,
                          peopleCount: groupPeople.length,
                          // The lead is someone active: not news here.
                          leadName: list == _StaffList.active
                              ? staff
                                    .peopleById[location.personInChargeId]
                                    ?.firstName
                              : null,
                        ),
                      ),
                      for (final person in groupPeople)
                        _LineBelow(
                          child: _EmployeeRow(
                            key: ValueKey('employee-${person.id}'),
                            person: person,
                            leadColor: staff.leads(person)
                                ? location.color
                                : null,
                            onEdit: person.isActive
                                ? () => onEdit(person)
                                : null,
                            hours: _WeekHours(
                              scheduled: staff.hoursOf(person),
                              contract: person.contractHours,
                              color: location.color,
                            ),
                            action: person.isActive
                                ? null
                                : TextButton(
                                    onPressed: () => onRestore(person),
                                    // The theme's own size and padding: a
                                    // squeezed compact button cut the text.
                                    child: const Text('Restore'),
                                  ),
                          ),
                        ),
                    ],
                    if (people.isEmpty) const _NoneArchived(),
                    if (list == _StaffList.active) const _TableHint(),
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

    return _LineBelow(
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
