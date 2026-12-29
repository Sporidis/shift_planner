import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/presentation/employee_draft.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';

/// Opens the employee dialog on top of the page. Gives back what the
/// manager chose, or `null` when they cancel. Doing it is the page's job.
Future<EmployeeDialogChoice?> showEmployeeDialog(
  BuildContext context, {
  required EmployeeDraft draft,
  required Map<String, Location> locations,
  required Map<String, Person> people,
}) => showDialog<EmployeeDialogChoice>(
  context: context,
  builder: (_) =>
      EmployeeDialog(draft: draft, locations: locations, people: people),
);

/// What the manager chose in the employee dialog. Sealed, so the page has
/// to handle every choice.
sealed class EmployeeDialogChoice {
  const new();
}

/// Save the form as it was filled in.
final class SaveEmployeeChoice extends EmployeeDialogChoice {
  const new(this.draft);

  final EmployeeDraft draft;
}

/// Archive the person with [personId]: off the staff, but kept in old
/// weeks.
final class ArchiveEmployeeChoice extends EmployeeDialogChoice {
  const new(this.personId);

  final String personId;
}

/// Add or edit an employee: their name, job, home, contract hours, whether
/// they are a student, and whether they lead their home.
///
/// A field says what is wrong with it once it has been typed in, or once
/// Save was tapped: not on a form just opened. Saving it is the page's
/// job; this gives the form back through `Navigator.maybePop`.
class EmployeeDialog extends StatefulWidget {
  const new({
    required this.draft,
    required this.locations,
    required this.people,
    super.key,
  });

  static const saveButtonKey = Key('employee-dialog-save');
  static const homeKey = Key('employee-dialog-home');
  static const leadKey = Key('employee-dialog-lead');
  static const archiveKey = Key('employee-dialog-archive');

  /// What the form starts with: empty for a new employee, their details
  /// to edit one.
  final EmployeeDraft draft;

  /// Every location by id: the homes to choose from, and who leads them.
  final Map<String, Location> locations;

  /// Everyone by id, to name who gets replaced as lead.
  final Map<String, Person> people;

  @override
  State<EmployeeDialog> createState() => _EmployeeDialogState();
}

/// The fields that say what is wrong with them once typed in.
enum _Field { firstName, lastName, contractHours }

class _EmployeeDialogState extends State<EmployeeDialog> {
  late EmployeeDraft _draft = widget.draft;

  late final _firstName = TextEditingController(text: _draft.firstName);
  late final _lastName = TextEditingController(text: _draft.lastName);
  late final _contractHours = TextEditingController(
    text: _draft.contractHoursText,
  );

  /// The fields typed in so far.
  final _touched = <_Field>{};

  /// Set by the first Save with something wrong: from then on every field
  /// says what is wrong with it.
  bool _triedToSave = false;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _contractHours.dispose();
    super.dispose();
  }

  void _update(EmployeeDraft draft, {_Field? touching}) => setState(() {
    _draft = draft;
    if (touching != null) _touched.add(touching);
  });

  /// [error] once [field] was typed in or Save was tapped, else nothing.
  String? _errorOf(_Field field, String? error) =>
      _triedToSave || _touched.contains(field) ? error : null;

  void _save() {
    if (!_draft.canSave) {
      setState(() => _triedToSave = true);
      return;
    }
    Navigator.maybePop(context, SaveEmployeeChoice(_draft));
  }

  /// Homes in the order the app shows locations: shops by name, then the
  /// bakehouse.
  List<Location> get _homes =>
      widget.locations.values.toList()..sort((first, second) {
        if (first.isShop != second.isShop) return first.isShop ? -1 : 1;
        return first.name.compareTo(second.name);
      });

  @override
  Widget build(BuildContext context) {
    final title = _draft.isNew ? 'New employee' : 'Edit employee';
    final saveButton = FilledButton(
      key: EmployeeDialog.saveButtonKey,
      onPressed: _save,
      child: Text(_draft.isNew ? 'Add employee' : 'Save'),
    );
    final form = _form(context);
    final isWide = MediaQuery.sizeOf(context).width >= AppBreakpoints.wide;
    // Only someone on the staff can be archived: not a new person, and not
    // someone archived already (the archived list restores them).
    final personId = widget.draft.personId;
    final onArchive = personId == null || widget.draft.archivedAt != null
        ? null
        : () => Navigator.maybePop(context, ArchiveEmployeeChoice(personId));

    if (!isWide) {
      return Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Close',
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.maybePop(context),
            ),
            title: Text(title),
            actions: [
              if (onArchive != null)
                IconButton(
                  key: EmployeeDialog.archiveKey,
                  tooltip: 'Archive',
                  onPressed: onArchive,
                  icon: const Icon(Icons.archive_outlined),
                ),
              Padding(
                padding: const EdgeInsets.only(right: AppSpace.s3),
                child: saveButton,
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpace.s4),
            children: [form],
          ),
        ),
      );
    }

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s6,
                AppSpace.s3,
                AppSpace.s3,
                AppSpace.s3,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.maybePop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpace.s6),
                child: form,
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s4,
                vertical: AppSpace.s3,
              ),
              child: Row(
                spacing: AppSpace.s2,
                children: [
                  // Away from Save, so it isn't hit by mistake.
                  if (onArchive != null)
                    TextButton.icon(
                      key: EmployeeDialog.archiveKey,
                      onPressed: onArchive,
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                      icon: const Icon(Icons.archive_outlined),
                      label: const Text('Archive'),
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.maybePop(context),
                    child: const Text('Cancel'),
                  ),
                  saveButton,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _form(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final home = widget.locations[_draft.homeLocationId];
    final canLead = _draft.canLead(widget.locations);
    final jobError = _triedToSave ? _draft.jobError : null;
    final notices = _draft.leadNotices(widget.locations, widget.people);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s3,
          children: [
            Expanded(
              child: TextField(
                controller: _firstName,
                autofocus: _draft.isNew,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'First name',
                  errorText: _errorOf(_Field.firstName, _draft.firstNameError),
                ),
                onChanged: (value) => _update(
                  _draft.copyWith(firstName: value),
                  touching: _Field.firstName,
                ),
              ),
            ),
            Expanded(
              child: TextField(
                controller: _lastName,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Last name',
                  errorText: _errorOf(_Field.lastName, _draft.lastNameError),
                ),
                onChanged: (value) => _update(
                  _draft.copyWith(lastName: value),
                  touching: _Field.lastName,
                ),
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s2,
          children: [
            Text('Job', style: text.bodySmall?.copyWith(color: muted)),
            SegmentedButton<JobFunction>(
              // Nothing chosen for a new employee: they are no baker or
              // seller by default.
              emptySelectionAllowed: true,
              segments: const [
                ButtonSegment(value: JobFunction.baker, label: Text('Baker')),
                ButtonSegment(value: JobFunction.seller, label: Text('Sales')),
              ],
              selected: {?_draft.jobFunction},
              onSelectionChanged: (selection) {
                if (selection.isEmpty) return;
                _update(_draft.copyWith(jobFunction: selection.first));
              },
            ),
            if (jobError != null)
              Text(
                jobError,
                style: text.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s3,
          children: [
            Expanded(
              child: DropdownMenu<String>(
                key: EmployeeDialog.homeKey,
                label: const Text('Home'),
                expandedInsets: EdgeInsets.zero,
                initialSelection: _draft.homeLocationId,
                dropdownMenuEntries: [
                  for (final location in _homes)
                    DropdownMenuEntry(value: location.id, label: location.name),
                ],
                onSelected: (locationId) {
                  if (locationId == null) return;
                  _update(_draft.movedTo(locationId, widget.locations));
                },
              ),
            ),
            SizedBox(
              width: 160,
              child: TextField(
                controller: _contractHours,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Contract',
                  suffixText: 'h / week',
                  errorText: _errorOf(
                    _Field.contractHours,
                    _draft.contractHoursError,
                  ),
                  errorMaxLines: 2,
                ),
                onChanged: (value) => _update(
                  _draft.copyWith(contractHoursText: value),
                  touching: _Field.contractHours,
                ),
              ),
            ),
          ],
        ),
        Column(
          children: [
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _draft.isStudent,
              title: const Text('Student'),
              subtitle: const Text('Works weekends; weekdays get a warning'),
              onChanged: (value) =>
                  _update(_draft.asStudent(isStudent: value ?? false)),
            ),
            CheckboxListTile(
              key: EmployeeDialog.leadKey,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _draft.isLead,
              title: Text(home == null ? 'Lead' : 'Lead of ${home.name}'),
              subtitle: Text(
                _draft.isStudent
                    ? "Students can't be a lead"
                    : 'Can schedule this location',
              ),
              onChanged: canLead
                  ? (value) => _update(_draft.copyWith(isLead: value ?? false))
                  : null,
            ),
          ],
        ),
        for (final notice in notices) _Notice(notice),
      ],
    );
  }
}

/// What saving does to someone else's role, with an orange dot: worth
/// knowing, not wrong.
class _Notice extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s2,
      children: [
        Icon(Icons.info_outline, size: 18, color: AppTokens.of(context).warn),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}
