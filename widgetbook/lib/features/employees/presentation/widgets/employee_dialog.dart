import 'package:flutter/material.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/presentation/employee_draft.dart';
import 'package:shift_planner/features/employees/presentation/widgets/employee_dialog.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;
import 'package:widgetbook_workspace/features/schedule/sample_schedule.dart';

Widget _dialog(EmployeeDraft draft) {
  final schedule = sampleSchedule();
  return EmployeeDialog(
    draft: draft,
    locations: schedule.locations,
    people: schedule.people,
  );
}

/// Empty, with no job chosen. Tap Save to see every error at once, or type
/// in a field to see only its own.
@widgetbook.UseCase(name: 'New employee', type: EmployeeDialog)
Widget buildEmployeeDialogNew(BuildContext context) =>
    _dialog(const EmployeeDraft(homeLocationId: 'gent'));

/// Tom, who leads Gent. Untick the lead, or move him to Melle, and the
/// form says Gent will have no lead.
@widgetbook.UseCase(name: 'Edit a lead', type: EmployeeDialog)
Widget buildEmployeeDialogEdit(BuildContext context) {
  final tom = sampleSchedule().people['tom']!;
  return _dialog(EmployeeDraft.of(tom, isLead: true));
}

/// Sofie is to lead Gent, which Tom leads now: the form says he gets
/// replaced.
@widgetbook.UseCase(name: 'Replacing a lead', type: EmployeeDialog)
Widget buildEmployeeDialogReplacingLead(BuildContext context) => _dialog(
  const EmployeeDraft(
    homeLocationId: 'gent',
    firstName: 'Sofie',
    lastName: 'Peeters',
    jobFunction: JobFunction.seller,
    contractHoursText: '24',
    isLead: true,
  ),
);

/// A student: the lead box is off, and says why.
@widgetbook.UseCase(name: 'A student', type: EmployeeDialog)
Widget buildEmployeeDialogStudent(BuildContext context) => _dialog(
  const EmployeeDraft(
    homeLocationId: 'gent',
    firstName: 'Lotte',
    lastName: 'Wouters',
    jobFunction: JobFunction.seller,
    contractHoursText: '12',
    isStudent: true,
  ),
);

/// The way the app uses it: a button opens the dialog, and what it gives
/// back shows in a snack bar.
@widgetbook.UseCase(name: 'Opened from the page', type: EmployeeDialog)
Widget buildEmployeeDialogOpened(BuildContext context) {
  // A Scaffold, so the snack bar has somewhere to show.
  return Scaffold(
    body: Center(
      child: Builder(
        builder: (context) => FilledButton(
          onPressed: () async {
            final schedule = sampleSchedule();
            final choice = await showEmployeeDialog(
              context,
              draft: const EmployeeDraft(homeLocationId: 'gent'),
              locations: schedule.locations,
              people: schedule.people,
            );
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(switch (choice) {
                  null => 'Cancelled',
                  SaveEmployeeChoice(:final draft) =>
                    'Saved ${draft.toPerson()?.fullName}'
                        '${draft.isLead ? ', as lead' : ''}',
                  ArchiveEmployeeChoice(:final personId) =>
                    'Archived $personId',
                }),
              ),
            );
          },
          child: const Text('Open the employee dialog'),
        ),
      ),
    ),
  );
}
