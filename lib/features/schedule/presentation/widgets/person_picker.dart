import 'package:flutter/material.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/utils/hours.dart';
import 'package:shift_planner/core/widgets/person_avatar.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/presentation/employee_labels.dart';
import 'package:shift_planner/features/schedule/presentation/shift_choices.dart';

/// Who the shift is for: shows the chosen person and their week, and opens
/// a searchable list grouped by who is free on the day. Full screen on a
/// phone, a panel elsewhere.
class PersonPicker extends StatelessWidget {
  const new({
    required this.choices,
    required this.personId,
    required this.dayLabel,
    required this.onChanged,
    super.key,
  });

  /// Everyone to choose from, in [personChoices] order.
  final List<PersonChoice> choices;

  /// The person chosen now.
  final String personId;

  /// The shift's day for the group titles, e.g. "Tuesday 15".
  final String dayLabel;

  final ValueChanged<Person> onChanged;

  @override
  Widget build(BuildContext context) {
    final chosen = choices
        .where((choice) => choice.person.id == personId)
        .firstOrNull;

    return SearchAnchor(
      viewHintText: 'Search people',
      // At least as wide as a phone: the form column it opens from is
      // narrower than a readable list.
      viewConstraints: const BoxConstraints(
        minWidth: 360,
        maxWidth: 420,
        maxHeight: 460,
      ),
      builder: (context, controller) =>
          _ChosenPerson(choice: chosen, onTap: controller.openView),
      suggestionsBuilder: (context, controller) {
        final query = controller.text.trim().toLowerCase();
        final matching = [
          for (final choice in choices)
            if (choice.person.fullName.toLowerCase().contains(query)) choice,
        ];
        if (matching.isEmpty) {
          return const [ListTile(title: Text('Nobody matches.'))];
        }

        return [
          for (final availability in Availability.values)
            if (matching.any(
              (choice) => choice.availability == availability,
            )) ...[
              _GroupTitle(_groupTitle(availability, dayLabel)),
              for (final choice in matching)
                if (choice.availability == availability)
                  _PersonTile(
                    choice: choice,
                    isChosen: choice.person.id == personId,
                    onTap: () {
                      controller.closeView('');
                      onChanged(choice.person);
                    },
                  ),
            ],
        ];
      },
    );
  }
}

String _groupTitle(Availability availability, String dayLabel) =>
    switch (availability) {
      Availability.free => 'Free on $dayLabel',
      Availability.working => 'Already working on $dayLabel',
      Availability.absent => 'Absent',
    };

/// "Sales · student · 24 / 30 h".
String _weekLabel(PersonChoice choice) {
  final person = choice.person;
  final hours =
      '${hoursLabel(choice.weekHours.inMinutes / 60)} / '
      '${hoursLabel(person.contractHours)} h';
  return [
    jobLabel(person.jobFunction),
    if (person.isStudent) 'student',
    hours,
  ].join(' · ');
}

/// The field in the form: the chosen person, tap to change.
class _ChosenPerson extends StatelessWidget {
  const new({required this.choice, required this.onTap});

  final PersonChoice? choice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final choice = this.choice;
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Employee',
          suffixIcon: Icon(Icons.expand_more),
        ),
        child: choice == null
            ? const Text('Choose someone')
            : Row(
                spacing: AppSpace.s2,
                children: [
                  PersonAvatar(
                    name: choice.person.fullName,
                    leadColor: choice.leadColor,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          choice.person.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          _weekLabel(choice),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(color: muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const new(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s4,
          AppSpace.s3,
          AppSpace.s4,
          AppSpace.s1,
        ),
        child: Text(
          title,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }
}

/// One person in the list: who, their week, and what they do that day.
class _PersonTile extends StatelessWidget {
  const new({
    required this.choice,
    required this.isChosen,
    required this.onTap,
  });

  final PersonChoice choice;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final statusColor = switch (choice.availability) {
      Availability.free => scheme.primary,
      Availability.working => scheme.onSurfaceVariant,
      Availability.absent => scheme.error,
    };

    return Opacity(
      // Absent people stay in the list, so the manager sees why they are
      // no option, but they step back.
      opacity: choice.availability == Availability.absent ? 0.6 : 1,
      // Every line stays one line: long names and statuses shorten with
      // "…" instead of wrapping, so each person is one even row.
      child: ListTile(
        selected: isChosen,
        onTap: onTap,
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
        horizontalTitleGap: AppSpace.s3,
        leading: PersonAvatar(
          name: choice.person.fullName,
          leadColor: choice.leadColor,
          size: 28,
        ),
        title: Text(
          choice.person.fullName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${_weekLabel(choice)} · ${choice.homeLocationName}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: ConstrainedBox(
          // The status never takes more than a third of the row.
          constraints: const BoxConstraints(maxWidth: 120),
          child: Text(
            choice.status,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: statusColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}
