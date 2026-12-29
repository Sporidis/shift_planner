import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/utils/dates.dart';
import 'package:shift_planner/core/widgets/content_switcher.dart';
import 'package:shift_planner/core/widgets/load_error.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/domain/use_cases/archive_employee.dart';
import 'package:shift_planner/features/employees/domain/use_cases/restore_employee.dart';
import 'package:shift_planner/features/employees/domain/use_cases/save_employee.dart';
import 'package:shift_planner/features/employees/presentation/employee_draft.dart';
import 'package:shift_planner/features/employees/presentation/providers/archive_employee_providers.dart';
import 'package:shift_planner/features/employees/presentation/providers/people_providers.dart';
import 'package:shift_planner/features/employees/presentation/providers/save_employee_provider.dart';
import 'package:shift_planner/features/employees/presentation/staff.dart';
import 'package:shift_planner/features/employees/presentation/widgets/employee_dialog.dart';
import 'package:shift_planner/features/employees/presentation/widgets/employee_table.dart';
import 'package:shift_planner/features/employees/presentation/widgets/employees_header.dart';
import 'package:shift_planner/features/locations/presentation/providers/location_providers.dart';
import 'package:shift_planner/features/schedule/presentation/providers/selected_week_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_hours_provider.dart';

/// Everyone who works here, by home location, with a way to add someone
/// and to edit anyone; and, on its own tab, who was archived, to restore
/// them.
///
/// New and changed people show up at once, here and in the timeline: both
/// watch the same streams from the database.
class EmployeesPage extends ConsumerStatefulWidget {
  const new({super.key});

  static const Key newEmployeeKey = EmployeesHeader.newEmployeeKey;

  @override
  ConsumerState<EmployeesPage> createState() => _EmployeesPageState();
}

class _EmployeesPageState extends ConsumerState<EmployeesPage> {
  StaffList _list = StaffList.active;

  @override
  Widget build(BuildContext context) {
    final people = ref.watch(allPeopleProvider);
    final locations = ref.watch(locationsProvider);

    if (people.hasError || locations.hasError) {
      return ContentSwitcher(
        state: _PageState.error,
        child: LoadError(
          message: "The employees couldn't be loaded.",
          onRetry: () => ref
            ..invalidate(allPeopleProvider)
            ..invalidate(locationsProvider),
        ),
      );
    }
    final peopleValue = people.value;
    final locationsValue = locations.value;
    if (peopleValue == null || locationsValue == null) {
      return const ContentSwitcher(
        state: _PageState.loading,
        child: EmployeeTableSkeleton(),
      );
    }

    // The hours planned in the week the schedule shows, by person: from
    // the shifts alone, not the whole schedule. Missing while that week
    // loads: the column then shows a dash.
    final staff = Staff(
      peopleValue,
      locationsValue,
      scheduledHours: ref.watch(weekHoursProvider).value,
    );
    final week = isoWeekOf(ref.watch(selectedWeekProvider));
    final listed = switch (_list) {
      StaffList.active => staff.active,
      StaffList.archived => staff.archived,
    };

    return ContentSwitcher(
      state: _PageState.loaded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EmployeesHeader(
            activeCount: staff.active.length,
            archivedCount: staff.archived.length,
            list: _list,
            onListChanged: (list) => setState(() => _list = list),
            onNew: () => _open(staff, staff.newEmployee()),
          ),
          Expanded(
            child: listed.isEmpty && _list == StaffList.active
                ? _NoEmployees(onNew: () => _open(staff, staff.newEmployee()))
                : EmployeeTable(
                    staff: staff,
                    people: listed,
                    list: _list,
                    week: week,
                    onEdit: (person) => _open(staff, staff.draftOf(person)),
                    onRestore: (person) => _restore(staff, person),
                  ),
          ),
        ],
      ),
    );
  }

  /// Opens the employee dialog for [draft], does what the manager chose
  /// there, and says how that went.
  Future<void> _open(Staff staff, EmployeeDraft draft) async {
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
    Staff staff,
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
    Staff staff,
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
  Future<void> _restore(Staff staff, Person person) async {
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

/// Which of its looks the page has, for [ContentSwitcher].
enum _PageState { loading, error, loaded }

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
