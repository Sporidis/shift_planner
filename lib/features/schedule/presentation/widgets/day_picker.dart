import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/theme/app_tokens.dart';
import 'package:shift_planner/features/schedule/presentation/shift_choices.dart';

/// The days of the week as seven buttons, each marked with what the person
/// already has that day: a dot in the location's color where they work, a
/// red line where they are absent. Days the location is closed are faded.
/// Hovering a day says it in words.
class DayPicker extends StatelessWidget {
  const new({
    required this.choices,
    required this.day,
    required this.onChanged,
    super.key,
  });

  /// The key of [day]'s button, for tests.
  static Key keyFor(DateTime day) =>
      ValueKey('day-picker-${day.year}-${day.month}-${day.day}');

  /// Monday to Sunday, from [dayChoices].
  final List<DayChoice> choices;

  /// The chosen day, at midnight.
  final DateTime day;

  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s1,
      children: [
        Text('Day', style: style),
        Row(
          spacing: 3,
          children: [
            for (final choice in choices)
              Expanded(
                child: _DayButton(
                  key: keyFor(choice.day),
                  choice: choice,
                  isChosen: choice.day == day,
                  onTap: () => onChanged(choice.day),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _DayButton extends StatelessWidget {
  const new({
    required this.choice,
    required this.isChosen,
    required this.onTap,
    super.key,
  });

  final DayChoice choice;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final foreground = isChosen ? scheme.onInverseSurface : scheme.onSurface;

    final button = Material(
      color: isChosen ? scheme.inverseSurface : scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(
          color: isChosen ? scheme.inverseSurface : scheme.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    DateFormat('E').format(choice.day),
                    style: text.labelSmall?.copyWith(color: foreground),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${choice.day.day}',
                    style: text.labelLarge?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _Mark(choice),
              ],
            ),
          ),
        ),
      ),
    );

    // Semantics outermost: the button's own node is what a screen reader
    // announces, with the same words the tooltip shows.
    return Semantics(
      button: true,
      selected: isChosen,
      inMutuallyExclusiveGroup: true,
      label: choice.semanticLabel,
      excludeSemantics: true,
      child: Tooltip(
        message: choice.semanticLabel,
        excludeFromSemantics: true,
        child: Opacity(
          opacity: choice.isClosed && !isChosen ? 0.55 : 1,
          child: button,
        ),
      ),
    );
  }
}

/// What the person already has that day: a red line when absent, a dot in
/// the location's color when they work, else empty space of the same size.
class _Mark extends StatelessWidget {
  const new(this.choice);

  final DayChoice choice;

  @override
  Widget build(BuildContext context) {
    final workColor = choice.workColor;
    if (choice.isAbsent) {
      return Container(
        width: 12,
        height: 3,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.error,
          borderRadius: BorderRadius.circular(2),
        ),
      );
    }
    if (workColor != null) {
      return Container(
        width: 5,
        height: 5,
        decoration: BoxDecoration(
          color: AppTokens.of(context).location(workColor).dot,
          shape: BoxShape.circle,
        ),
      );
    }
    return const SizedBox(width: 5, height: 5);
  }
}
