import 'package:flutter/material.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/presentation/shift_draft.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_dialog.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;
import 'package:widgetbook_workspace/features/schedule/sample_schedule.dart';

/// A 07:00–13:00 draft in the sample week, [day] days after its Monday.
ShiftDraft _draft(String personId, String locationId, int day) => ShiftDraft(
  personId: personId,
  locationId: locationId,
  day: DateTime(sampleMonday.year, sampleMonday.month, sampleMonday.day + day),
  startTime: const Duration(hours: 7),
  endTime: const Duration(hours: 13),
);

Widget _dialog(ShiftDraft draft) => ShiftDialog(
  draft: draft,
  schedule: sampleSchedule(),
  rules: const RulesEngine.standard(),
);

/// Nothing wrong: the button just says Save. Change the fields and watch
/// the rules answer.
@widgetbook.UseCase(name: 'New shift', type: ShiftDialog)
Widget buildShiftDialogNew(BuildContext context) =>
    _dialog(_draft('eva', 'melle', 3));

/// Lien is a student on a weekday: a warning, so Save anyway.
@widgetbook.UseCase(name: 'With a warning', type: ShiftDialog)
Widget buildShiftDialogWarning(BuildContext context) =>
    _dialog(_draft('lien', 'gent', 3));

/// Tom already works that morning: it overlaps, so it can't be saved.
/// The day beside the form shows both shifts.
@widgetbook.UseCase(name: 'Blocked', type: ShiftDialog)
Widget buildShiftDialogBlocked(BuildContext context) =>
    _dialog(_draft('tom', 'gent', 1));

/// The way the app uses it: a button opens the dialog, and whatever it
/// gives back shows in a snack bar.
@widgetbook.UseCase(name: 'Opened from the page', type: ShiftDialog)
Widget buildShiftDialogOpened(BuildContext context) {
  // A Scaffold, so the snack bar has somewhere to show.
  return Scaffold(
    body: Center(
      child: Builder(
        builder: (context) => FilledButton(
          onPressed: () async {
            final choice = await showShiftDialog(
              context,
              draft: _draft('eva', 'melle', 3),
              schedule: sampleSchedule(),
              rules: const RulesEngine.standard(),
            );
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(switch (choice) {
                  null => 'Cancelled',
                  SaveShiftChoice(:final joined) =>
                    'Saved ${joined.shift}'
                        '${joined.isJoined ? ', joined' : ''}',
                  DeleteShiftChoice(:final shiftId) => 'Deleted $shiftId',
                }),
              ),
            );
          },
          child: const Text('Open the shift dialog'),
        ),
      ),
    ),
  );
}
