import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/utils/hours.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/domain/location_order.dart';
import 'package:shift_planner/features/schedule/domain/entities/joined_shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/presentation/day_strip.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_labels.dart';
import 'package:shift_planner/features/schedule/presentation/shift_choices.dart';
import 'package:shift_planner/features/schedule/presentation/shift_draft.dart';
import 'package:shift_planner/features/schedule/presentation/shift_fixes.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/day_picker.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/day_strip_view.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/person_picker.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/rule_message_list.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_time_picker.dart';

/// Opens the shift dialog on top of the page. Gives back what the manager
/// chose, or `null` when they cancel.
Future<ShiftDialogChoice?> showShiftDialog(
  BuildContext context, {
  required ShiftDraft draft,
  required ScheduleContext schedule,
  required RulesEngine rules,
}) => showDialog<ShiftDialogChoice>(
  context: context,
  builder: (_) => ShiftDialog(draft: draft, schedule: schedule, rules: rules),
);

/// What the manager chose in the shift dialog. Sealed, so the page has to
/// handle every choice.
sealed class ShiftDialogChoice {
  const new();
}

/// Save the shift: the draft, joined with the shifts it touches.
final class SaveShiftChoice extends ShiftDialogChoice {
  const new(this.joined);

  final JoinedShift joined;
}

/// Delete the existing shift with [shiftId].
final class DeleteShiftChoice extends ShiftDialogChoice {
  const new(this.shiftId);

  final String shiftId;
}

/// Fill in a new shift: who, which day, where and when. Beside the form,
/// the day at that location shows everyone's shifts; the rules check the
/// shift while it is being filled in, and a blocking one stops saving.
///
/// Wide screens get the form and the day side by side; phones get it full
/// screen, one under the other.
///
/// Gives the result back through `Navigator.maybePop`: saving it is the
/// page's job. "Maybe", because shown on its own (in Widgetbook) there is
/// no route under it to go back to.
class ShiftDialog extends StatefulWidget {
  const new({
    required this.draft,
    required this.schedule,
    required this.rules,
    super.key,
  });

  static const saveButtonKey = Key('shift-dialog-save');
  static const deleteButtonKey = Key('shift-dialog-delete');

  /// What the dialog starts with, e.g. the person and day of an empty spot.
  final ShiftDraft draft;

  /// The week the shift goes into: its people, locations and other shifts.
  final ScheduleContext schedule;

  final RulesEngine rules;

  @override
  State<ShiftDialog> createState() => _ShiftDialogState();
}

class _ShiftDialogState extends State<ShiftDialog> {
  late ShiftDraft _draft = widget.draft;

  // What the dialog shows, worked out from the draft. Kept here and worked
  // out again only when the draft changes, not on every frame: dragging
  // the time slider rebuilds the dialog many times a second.
  late DraftCheck _check;
  late DayStrip _dayStrip;
  late List<PersonChoice> _personChoices;
  late List<DayChoice> _dayChoices;

  /// The fixes found so far for each of [_check]'s violations: finding one
  /// runs the rules again, so each is looked for once.
  final _fixesByViolation = <RuleViolation, List<ShiftFix>>{};

  ScheduleContext get _schedule => widget.schedule;

  @override
  void initState() {
    super.initState();
    _workOut(previous: null);
  }

  void _update(ShiftDraft draft) {
    if (draft == _draft) return;
    final previous = _draft;
    setState(() {
      _draft = draft;
      _workOut(previous: previous);
    });
  }

  /// Works out what depends on the draft again. The choices only depend on
  /// part of it, so moving the time leaves them as they are.
  void _workOut({required ShiftDraft? previous}) {
    _check = checkDraft(_draft, _schedule, widget.rules);
    _dayStrip = buildDayStrip(_check);
    _fixesByViolation.clear();

    if (previous == null ||
        previous.day != _draft.day ||
        previous.locationId != _draft.locationId) {
      _personChoices = personChoices(
        schedule: _schedule,
        day: _draft.day,
        locationId: _draft.locationId,
      );
    }
    // Without a week to plan in, the days follow the draft's day.
    final daysFollowDraft = _schedule.weekStart == null;
    if (previous == null ||
        previous.personId != _draft.personId ||
        previous.locationId != _draft.locationId ||
        (daysFollowDraft && previous.day != _draft.day)) {
      _dayChoices = dayChoices(
        schedule: _schedule,
        personId: _draft.personId,
        locationId: _draft.locationId,
        days: _weekDays,
      );
    }
  }

  List<ShiftFix> _fixesOf(RuleViolation violation) =>
      _fixesByViolation.putIfAbsent(
        violation,
        () => fixesFor(
          violation,
          draft: _draft,
          schedule: _schedule,
          engine: widget.rules,
        ),
      );

  /// A new person keeps the location, unless it doesn't suit their job:
  /// then it becomes their home location.
  void _choosePerson(Person person) {
    final location = _schedule.locations[_draft.locationId];
    final suits =
        location != null &&
        location.isShop == (person.jobFunction == JobFunction.seller);

    _update(
      _draft.copyWith(
        personId: person.id,
        locationId: suits ? location.id : person.homeLocationId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final check = _check;
    final isWide = MediaQuery.sizeOf(context).width >= AppBreakpoints.wide;

    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        PersonPicker(
          choices: _personChoices,
          personId: _draft.personId,
          dayLabel: DateFormat('EEEE d').format(_draft.day),
          onChanged: _choosePerson,
        ),
        DayPicker(
          choices: _dayChoices,
          day: _draft.day,
          onChanged: (day) => _update(_draft.copyWith(day: day)),
        ),
        _LocationField(
          locations: locationsInOrder(_schedule.locations.values),
          locationId: _draft.locationId,
          onChanged: (id) => _update(_draft.copyWith(locationId: id)),
        ),
        ShiftTimePicker(
          start: _draft.startTime,
          end: _draft.endTime,
          length: _draft.duration,
          onChanged: (start, end) =>
              _update(_draft.copyWith(startTime: start, endTime: end)),
        ),
      ],
    );
    final review = _Review(
      check: check,
      dayStrip: _dayStrip,
      fixesOf: _fixesOf,
      onFix: _update,
    );
    final saveButton = FilledButton(
      key: ShiftDialog.saveButtonKey,
      onPressed: check.canSave
          ? () => Navigator.maybePop(context, SaveShiftChoice(check.joined))
          : null,
      child: Text(_saveLabel(check)),
    );

    final title = _draft.isNew ? 'New shift' : 'Edit shift';
    // Only a stored shift can be deleted. Its id never changes while it is
    // edited, so the one it was opened with is the one to delete.
    final shiftId = widget.draft.shiftId;
    final onDelete = shiftId == null
        ? null
        : () => Navigator.maybePop(context, DeleteShiftChoice(shiftId));
    return isWide
        ? _WideLayout(
            title: title,
            form: form,
            review: review,
            footNote: _footNote(check),
            saveButton: saveButton,
            onDelete: onDelete,
          )
        : _FullScreenLayout(
            title: title,
            form: form,
            review: review,
            footNote: _footNote(check),
            saveButton: saveButton,
            onDelete: onDelete,
          );
  }

  /// Monday to Sunday of the week the dialog plans in.
  List<DateTime> get _weekDays {
    final monday = _schedule.weekStart ?? _draft.day;
    return [
      for (var i = 0; i < DateTime.daysPerWeek; i++)
        DateTime(monday.year, monday.month, monday.day + i),
    ];
  }
}

/// What the save button says: whether it can save, and with what.
String _saveLabel(DraftCheck check) {
  if (!check.canSave) return "Can't save";
  if (check.warnings.isNotEmpty) return 'Save anyway';
  return 'Save';
}

/// Under the form: how many problems are left, or else what the shift does
/// to the person's week, e.g. "Brings Tom to 12 / 16 h".
String _footNote(DraftCheck check) {
  final blocking = check.blocking.length;
  if (blocking > 0) {
    return blocking == 1 ? '1 problem to fix' : '$blocking problems to fix';
  }

  final context = check.checkedContext;
  final personId = check.joined.shift.personId;
  final person = context.people[personId];
  if (person == null) return '';

  final scheduled = context.shiftsInWeek
      .where((shift) => shift.personId == personId)
      .fold(Duration.zero, (total, shift) => total + shift.duration);
  return 'Brings ${person.firstName} to '
      '${hoursLabel(scheduled.inMinutes / 60)} / '
      '${hoursLabel(person.contractHours)} h';
}

/// The form and the day side by side, in a dialog.
class _WideLayout extends StatelessWidget {
  const new({
    required this.title,
    required this.form,
    required this.review,
    required this.footNote,
    required this.saveButton,
    this.onDelete,
  });

  /// "New shift" or "Edit shift".
  final String title;
  final Widget form;
  final Widget review;
  final String footNote;
  final Widget saveButton;

  /// Deletes the shift; `null` for a new one, which has nothing to delete.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      // A fixed width, not AlertDialog's measuring: the day strip inside
      // uses LayoutBuilders, which can't be measured in advance.
      child: SizedBox(
        width: 800,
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
              child: _TitleBar(title),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 320,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpace.s6,
                          AppSpace.s5,
                          AppSpace.s4,
                          AppSpace.s6,
                        ),
                        child: form,
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpace.s4,
                          AppSpace.s5,
                          AppSpace.s6,
                          AppSpace.s6,
                        ),
                        child: review,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s6,
                AppSpace.s3,
                AppSpace.s4,
                AppSpace.s3,
              ),
              child: Row(
                spacing: AppSpace.s2,
                children: [
                  if (onDelete case final onDelete?)
                    TextButton.icon(
                      key: ShiftDialog.deleteButtonKey,
                      onPressed: onDelete,
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete'),
                    ),
                  Expanded(child: _FootNote(footNote)),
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
}

/// The form, then the day under it, full screen: for phones. Save sits in
/// the top bar, as Material does for full-screen dialogs.
class _FullScreenLayout extends StatelessWidget {
  const new({
    required this.title,
    required this.form,
    required this.review,
    required this.footNote,
    required this.saveButton,
    this.onDelete,
  });

  /// "New shift" or "Edit shift".
  final String title;
  final Widget form;
  final Widget review;
  final String footNote;
  final Widget saveButton;

  /// Deletes the shift; `null` for a new one, which has nothing to delete.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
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
            if (onDelete case final onDelete?)
              IconButton(
                key: ShiftDialog.deleteButtonKey,
                tooltip: 'Delete shift',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
              ),
            Padding(
              padding: const EdgeInsets.only(right: AppSpace.s3),
              child: saveButton,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppSpace.s4),
          children: [
            form,
            const Divider(height: AppSpace.s8),
            review,
            const SizedBox(height: AppSpace.s4),
            _FootNote(footNote),
          ],
        ),
      ),
    );
  }
}

/// The dialog's [title] and a close button.
class _TitleBar extends StatelessWidget {
  const new(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
        IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.maybePop(context),
        ),
      ],
    );
  }
}

class _FootNote extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    );
  }
}

/// What the manager needs to decide: the day at that location, what the
/// rules say, and whether it joins a shift.
class _Review extends StatelessWidget {
  const new({
    required this.check,
    required this.dayStrip,
    required this.fixesOf,
    required this.onFix,
  });

  final DraftCheck check;

  /// The day at that location, worked out from [check].
  final DayStrip dayStrip;

  /// The fixes for one of [check]'s violations.
  final List<ShiftFix> Function(RuleViolation violation) fixesOf;

  /// Fills in the form with a fix.
  final ValueChanged<ShiftDraft> onFix;

  @override
  Widget build(BuildContext context) {
    final messages = [
      for (final violation in check.violations)
        RuleMessage(
          text: violationMessage(violation, check.checkedContext),
          isBlocking: violation.severity == Severity.block,
          actions: [
            for (final fix in fixesOf(violation))
              RuleAction(label: fix.label, onPressed: () => onFix(fix.draft)),
          ],
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        DayStripView(strip: dayStrip),
        RuleMessageList(messages: messages),
        if (check.joined.isJoined && check.canSave)
          _Note(
            icon: Icons.link,
            text: joinedShiftMessage(check.joined, check.checkedContext),
          ),
        if (check.violations.isEmpty)
          const _Note(icon: Icons.check, text: 'No rule problems.'),
      ],
    );
  }
}

/// A grey icon and a sentence: news that needs no action.
class _Note extends StatelessWidget {
  const new({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s2,
      children: [
        Icon(icon, size: 16, color: color),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// One chip per location, in the location's color when chosen.
class _LocationField extends StatelessWidget {
  const new({
    required this.locations,
    required this.locationId,
    required this.onChanged,
  });

  final List<Location> locations;
  final String locationId;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s1,
      children: [
        Text(
          'Location',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        Semantics(
          label: 'Location',
          child: Wrap(
            spacing: AppSpace.s1,
            runSpacing: AppSpace.s1,
            children: [
              for (final location in locations)
                _LocationChip(
                  location: location,
                  selected: location.id == locationId,
                  onSelected: () => onChanged(location.id),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LocationChip extends StatelessWidget {
  const new({
    required this.location,
    required this.selected,
    required this.onSelected,
  });

  final Location location;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = AppTokens.of(context).location(location.color);
    final scheme = Theme.of(context).colorScheme;

    return ChoiceChip(
      label: Text(location.name),
      selected: selected,
      showCheckmark: false,
      // The same size as the other small controls in the form.
      visualDensity: VisualDensity.compact,
      avatar: CircleAvatar(radius: 4, backgroundColor: colors.dot),
      selectedColor: colors.background,
      labelStyle: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: selected ? colors.foreground : scheme.onSurface),
      side: BorderSide(color: selected ? colors.dot : scheme.outlineVariant),
      onSelected: (_) => onSelected(),
    );
  }
}
