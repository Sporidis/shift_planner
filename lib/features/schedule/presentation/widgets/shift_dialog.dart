import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/core/utils/dates.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/presentation/shift_draft.dart';
import 'package:shift_planner/features/schedule/presentation/week_grid.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/person_cell.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/rule_message_list.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_preview.dart';

/// Opens the shift dialog on top of the page. Gives the filled-in draft
/// back when the manager saves, `null` when they cancel.
Future<ShiftDraft?> showShiftDialog(
  BuildContext context, {
  required ShiftDraft draft,
  required ScheduleContext schedule,
  required RulesEngine rules,
}) => showDialog<ShiftDraft>(
  context: context,
  builder: (_) =>
      ShiftDialog(draft: draft, schedule: schedule, rules: rules),
);

/// Fill in a new shift: who, which day, where and when. The rules check it
/// while it is being filled in, and a blocking one stops it from being
/// saved.
///
/// Gives the draft back through `Navigator.maybePop`: saving it is the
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

  ScheduleContext get _schedule => widget.schedule;

  void _update(ShiftDraft draft) => setState(() => _draft = draft);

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
    final check = checkDraft(_draft, _schedule, widget.rules);
    final text = Theme.of(context).textTheme;
    final location = _schedule.locations[_draft.locationId];

    return Dialog(
      // A fixed width, not AlertDialog's measuring: the preview inside
      // uses a LayoutBuilder, which can't be measured in advance.
      child: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.s6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text('New shift', style: text.titleMedium),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.maybePop(context),
                  ),
                ],
              ),
              _PersonField(
                people: _activePeople,
                personId: _draft.personId,
                onChanged: _choosePerson,
              ),
              _DayField(
                days: _weekDays,
                day: _draft.day,
                onChanged: (day) => _update(_draft.copyWith(day: day)),
              ),
              _LocationField(
                locations: locationsInOrder(_schedule.locations.values),
                locationId: _draft.locationId,
                onChanged: (id) => _update(_draft.copyWith(locationId: id)),
              ),
              _TimeFields(
                draft: _draft,
                onChanged: _update,
              ),
              if (location != null)
                ShiftPreview(
                  day: _draft.day,
                  start: _draft.start,
                  end: _draft.end,
                  color: location.color,
                  isBlocked: !check.canSave,
                ),
              RuleMessageList(violations: check.violations),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: AppSpace.s2,
                children: [
                  TextButton(
                    onPressed: () => Navigator.maybePop(context),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    key: ShiftDialog.saveButtonKey,
                    onPressed: check.canSave
                        ? () => Navigator.maybePop(context, _draft)
                        : null,
                    child: Text(_saveLabel(check)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Everyone who can still be planned, by name.
  List<Person> get _activePeople => [
    for (final person in _schedule.people.values)
      if (person.isActive) person,
  ]..sort((a, b) => a.fullName.compareTo(b.fullName));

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

class _PersonField extends StatelessWidget {
  const new({
    required this.people,
    required this.personId,
    required this.onChanged,
  });

  final List<Person> people;
  final String personId;
  final ValueChanged<Person> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: personId,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Employee'),
      items: [
        for (final person in people)
          DropdownMenuItem(
            value: person.id,
            child: Text(
              [
                person.fullName,
                if (person.jobFunction == JobFunction.baker) 'baker',
                if (person.isStudent) 'student',
              ].join(' · '),
            ),
          ),
      ],
      onChanged: (id) =>
          onChanged(people.firstWhere((person) => person.id == id)),
    );
  }
}

class _DayField extends StatelessWidget {
  const new({required this.days, required this.day, required this.onChanged});

  final List<DateTime> days;
  final DateTime day;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final format = DateFormat('EEEE d MMMM');

    return DropdownButtonFormField<DateTime>(
      initialValue: day,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Day'),
      items: [
        for (final day in days)
          DropdownMenuItem(value: day, child: Text(format.format(day))),
      ],
      onChanged: (day) => onChanged(day!),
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
    return Semantics(
      label: 'Location',
      child: Wrap(
        spacing: AppSpace.s2,
        runSpacing: AppSpace.s2,
        children: [
          for (final location in locations)
            _LocationChip(
              location: location,
              selected: location.id == locationId,
              onSelected: () => onChanged(location.id),
            ),
        ],
      ),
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
      avatar: CircleAvatar(radius: 4, backgroundColor: colors.dot),
      selectedColor: colors.background,
      labelStyle: TextStyle(
        color: selected ? colors.foreground : scheme.onSurface,
      ),
      side: BorderSide(color: selected ? colors.dot : scheme.outlineVariant),
      onSelected: (_) => onSelected(),
    );
  }
}

/// Start and end, every half hour from 03:00, and how long that makes.
class _TimeFields extends StatelessWidget {
  const new({required this.draft, required this.onChanged});

  final ShiftDraft draft;
  final ValueChanged<ShiftDraft> onChanged;

  /// 03:00, 03:30, … 23:30.
  static final List<Duration> _times = [
    for (var minutes = 3 * 60; minutes < 24 * 60; minutes += 30)
      Duration(minutes: minutes),
  ];

  @override
  Widget build(BuildContext context) {
    final hours = draft.duration.inMinutes / 60;

    return Row(
      spacing: AppSpace.s3,
      children: [
        Expanded(
          child: _timeField(
            label: 'Start',
            value: draft.startTime,
            onChanged: (time) => onChanged(draft.copyWith(startTime: time)),
          ),
        ),
        Expanded(
          child: _timeField(
            label: 'End',
            value: draft.endTime,
            onChanged: (time) => onChanged(draft.copyWith(endTime: time)),
          ),
        ),
        Text('${hoursLabel(hours)} h'),
      ],
    );
  }

  Widget _timeField({
    required String label,
    required Duration value,
    required ValueChanged<Duration> onChanged,
  }) {
    return DropdownButtonFormField<Duration>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final time in _times)
          DropdownMenuItem(value: time, child: Text(clockTimeOf(time))),
      ],
      onChanged: (time) => onChanged(time!),
    );
  }
}
