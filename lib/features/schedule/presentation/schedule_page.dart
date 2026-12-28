import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/schedule/domain/entities/joined_shift.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/use_cases/save_shift.dart';
import 'package:shift_planner/features/schedule/presentation/providers/delete_shift_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/save_shift_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/schedule_context_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/selected_week_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_grid_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_issues_provider.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_labels.dart';
import 'package:shift_planner/features/schedule/presentation/shift_draft.dart';
import 'package:shift_planner/features/schedule/presentation/week_grid.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/empty_week.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_dialog.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_header.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_timeline.dart';

/// The manager's week: the week header on top, and below it the timeline,
/// an empty week, a loading spinner or an error.
class SchedulePage extends ConsumerWidget {
  const new({super.key});

  /// Opens a new shift for [person] on [day], or for the first person when
  /// nobody is chosen yet.
  Future<void> _addShift(
    BuildContext context,
    WidgetRef ref, {
    required DateTime day,
    Person? person,
  }) async {
    // Taken before the first wait: the page may be rebuilt meanwhile, but
    // the messenger stays.
    final messenger = ScaffoldMessenger.of(context);
    final schedule = await ref.read(scheduleContextProvider.future);

    final forPerson = person ?? _firstActivePerson(schedule);
    if (forPerson == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Add an employee first.')),
      );
      return;
    }

    if (!context.mounted) return;
    await _openInDialog(context, ref, ShiftDraft.suggested(forPerson, day));
  }

  /// Opens the shift dialog for [draft], does what the manager chose there,
  /// and says how that went. Shared by adding and editing a shift.
  Future<void> _openInDialog(
    BuildContext context,
    WidgetRef ref,
    ShiftDraft draft,
  ) async {
    // Taken before the first wait: the page may be rebuilt meanwhile, but
    // the messenger stays.
    final messenger = ScaffoldMessenger.of(context);
    final schedule = await ref.read(scheduleContextProvider.future);
    if (!context.mounted) return;

    final choice = await showShiftDialog(
      context,
      draft: draft,
      schedule: schedule,
      rules: ref.read(rulesEngineProvider),
    );
    switch (choice) {
      case null:
        return;
      case SaveShiftChoice(:final joined):
        await _saveShift(messenger, ref, schedule, joined, wasNew: draft.isNew);
      case DeleteShiftChoice(:final shiftId):
        await _deleteShift(messenger, ref, schedule, shiftId);
    }
  }

  /// Saves [joined] and says what it has become.
  Future<void> _saveShift(
    ScaffoldMessengerState messenger,
    WidgetRef ref,
    ScheduleContext schedule,
    JoinedShift joined, {
    required bool wasNew,
  }) async {
    // New only for a new shift that joined nothing: an edited or joined
    // shift keeps an id that is already stored.
    final result = await ref.read(saveShiftProvider)(
      SaveShiftInput(joined, isNew: wasNew && !joined.isJoined),
    );
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          Ok() => savedShiftMessage(joined, schedule, wasNew: wasNew),
          Err() => "The shift couldn't be saved. Try again.",
        }),
      ),
    );
  }

  /// Deletes the shift with [shiftId] right away, with an Undo in the snack
  /// bar instead of an "Are you sure?" first: quicker, and a mistake is one
  /// tap to put right.
  Future<void> _deleteShift(
    ScaffoldMessengerState messenger,
    WidgetRef ref,
    ScheduleContext schedule,
    String shiftId,
  ) async {
    // Kept before it goes, so Undo can put it back exactly as it was.
    final deletedShift = schedule.shifts.firstWhere(
      (shift) => shift.id == shiftId,
    );
    final result = await ref.read(deleteShiftProvider)(shiftId);
    if (result case Err()) {
      messenger.showSnackBar(
        const SnackBar(content: Text("The shift couldn't be deleted.")),
      );
      return;
    }

    // Read now, not when Undo is tapped: by then the page may be gone, and
    // its ref with it.
    final saveShift = ref.read(saveShiftProvider);
    messenger.showSnackBar(
      SnackBar(
        content: Text(deletedShiftMessage(deletedShift, schedule)),
        action: SnackBarAction(
          label: 'Undo',
          // Saved again under its own id, so it comes back unchanged.
          onPressed: () => saveShift(
            SaveShiftInput(
              JoinedShift(shift: deletedShift, joinedShifts: const []),
              isNew: false,
            ),
          ),
        ),
      ),
    );
  }

  /// The first person who can still be planned, by name.
  Person? _firstActivePerson(ScheduleContext schedule) {
    final active = [
      for (final person in schedule.people.values)
        if (person.isActive) person,
    ]..sort((first, second) => first.fullName.compareTo(second.fullName));
    return active.firstOrNull;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekStart = ref.watch(selectedWeekProvider);
    final week = ref.read(selectedWeekProvider.notifier);
    final grid = ref.watch(weekGridProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WeekHeader(
          weekStart: weekStart,
          onPrevious: week.previous,
          onNext: week.next,
          issueCount: grid.value?.issues.length,
        ),
        Expanded(
          child: _WeekBody(
            weekStart: weekStart,
            grid: grid,
            onRetry: () => reloadSchedule(ref),
            onShiftTap: (shift) =>
                _openInDialog(context, ref, ShiftDraft.of(shift)),
            onAddShift: (person, day) =>
                _addShift(context, ref, day: day, person: person),
            onNewShift: () => _addShift(context, ref, day: weekStart),
          ),
        ),
      ],
    );
  }
}

/// Picks what the week shows, from how far its data is.
class _WeekBody extends StatelessWidget {
  const new({
    required this.weekStart,
    required this.grid,
    required this.onRetry,
    required this.onShiftTap,
    required this.onAddShift,
    required this.onNewShift,
  });

  final DateTime weekStart;
  final AsyncValue<WeekGrid> grid;
  final VoidCallback onRetry;

  /// A shift that is tapped: open it to edit it.
  final void Function(Shift shift) onShiftTap;

  /// The + in an empty spot: a shift for that person on that day.
  final void Function(Person person, DateTime day) onAddShift;

  /// "New shift" in an empty week: nobody chosen yet.
  final VoidCallback onNewShift;

  @override
  Widget build(BuildContext context) {
    if (grid.hasError) return _LoadError(onRetry: onRetry);

    // While another week loads, the last one stays visible: no flash of a
    // spinner on every click of an arrow.
    final value = grid.value;
    if (value == null) return const Center(child: CircularProgressIndicator());

    if (value.isEmpty) {
      return EmptyWeek(weekStart: weekStart, onNewShift: onNewShift);
    }
    return WeekTimeline(
      grid: value,
      onShiftTap: onShiftTap,
      onAddShift: onAddShift,
    );
  }
}

/// Says the week could not be loaded, with a way to try again.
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
            "This week couldn't be loaded.",
            style: Theme.of(context).textTheme.titleMedium,
          ),
          OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}
