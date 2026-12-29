import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/core/theme/app_constants.dart';
import 'package:shift_planner/core/widgets/content_switcher.dart';
import 'package:shift_planner/core/widgets/load_error.dart';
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
import 'package:shift_planner/features/schedule/presentation/widgets/issues_panel.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/shift_dialog.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_header.dart';
import 'package:shift_planner/features/schedule/presentation/widgets/week_timeline.dart';

/// The manager's week: the week header on top, and below it the timeline,
/// an empty week, a loading spinner or an error. Beside the timeline, on
/// wide screens, the week's issues.
class SchedulePage extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends ConsumerState<SchedulePage> {
  /// Whether the issues panel is open beside the week. Open at first: what
  /// is wrong is the first thing a planner wants to see. Phones show the
  /// issues in a bottom sheet instead.
  bool _isIssuesPanelOpen = true;

  /// The issue the manager tapped last, pointed out in the timeline.
  TimelineFocus? _focus;

  /// Counts the taps on issues, so tapping the same one again flashes it
  /// again.
  int _focusRound = 0;

  /// Points [issue] out in the timeline: its shift, day or row scrolls into
  /// view and flashes.
  void _locate(GridIssue issue) {
    setState(() {
      _focusRound++;
      _focus = TimelineFocus(issue.violation, round: _focusRound);
    });
  }

  /// Moves to another week. The pointed-out issue is of this week: it must
  /// not flash again when the manager comes back.
  void _changeWeek(VoidCallback move) {
    setState(() => _focus = null);
    move();
  }

  /// Opens a new shift for [person] on [day], or for the first person when
  /// nobody is chosen yet.
  Future<void> _addShift({required DateTime day, Person? person}) async {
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

    if (!mounted) return;
    await _openInDialog(ShiftDraft.suggested(forPerson, day));
  }

  /// Opens the shift dialog for [draft], does what the manager chose there,
  /// and says how that went. Shared by adding and editing a shift.
  Future<void> _openInDialog(ShiftDraft draft) async {
    // Taken before the first wait: the page may be rebuilt meanwhile, but
    // the messenger stays.
    final messenger = ScaffoldMessenger.of(context);
    final schedule = await ref.read(scheduleContextProvider.future);
    if (!mounted) return;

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
        await _saveShift(messenger, schedule, joined, wasNew: draft.isNew);
      case DeleteShiftChoice(:final shiftId):
        await _deleteShift(messenger, schedule, shiftId);
    }
  }

  /// Saves [joined] and says what it has become.
  Future<void> _saveShift(
    ScaffoldMessengerState messenger,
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

  /// The header's issues button: opens or closes the panel beside the
  /// week, or on a phone shows the issues in a bottom sheet.
  void _onIssuesPressed(List<GridIssue> issues, {required bool isWide}) {
    if (isWide) {
      setState(() => _isIssuesPanelOpen = !_isIssuesPanelOpen);
      return;
    }
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(
          child: IssuesPanel(
            issues: issues,
            onIssueTap: (issue) {
              // The sheet covers the week: close it first, then show where.
              Navigator.pop(sheetContext);
              _locate(issue);
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final weekStart = ref.watch(selectedWeekProvider);
    final week = ref.read(selectedWeekProvider.notifier);
    final grid = ref.watch(weekGridProvider);
    final issues = grid.value?.issues;
    final isWide = MediaQuery.sizeOf(context).width >= AppBreakpoints.wide;
    // Only beside a planned week: an empty week has its own call to action.
    final showsPanel =
        isWide && _isIssuesPanelOpen && !(grid.value?.isEmpty ?? true);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WeekHeader(
          weekStart: weekStart,
          onPrevious: () => _changeWeek(week.previous),
          onNext: () => _changeWeek(week.next),
          issueCount: issues?.length,
          isIssuesPanelOpen: showsPanel,
          onIssuesPressed: issues == null
              ? null
              : () => _onIssuesPressed(issues, isWide: isWide),
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _WeekBody(
                  weekStart: weekStart,
                  grid: grid,
                  onRetry: () => reloadSchedule(ref),
                  onShiftTap: (shift) => _openInDialog(ShiftDraft.of(shift)),
                  onAddShift: (person, day) =>
                      _addShift(day: day, person: person),
                  onNewShift: () => _addShift(day: weekStart),
                  focus: _focus,
                ),
              ),
              if (showsPanel && issues != null)
                _SidePanel(issues: issues, onIssueTap: _locate),
            ],
          ),
        ),
      ],
    );
  }
}

/// The issues beside the week, with a line between them.
class _SidePanel extends StatelessWidget {
  const new({required this.issues, required this.onIssueTap});

  final List<GridIssue> issues;
  final void Function(GridIssue issue) onIssueTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300,
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      child: IssuesPanel(issues: issues, onIssueTap: onIssueTap),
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
    required this.focus,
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

  /// The issue to point out in the timeline.
  final TimelineFocus? focus;

  @override
  Widget build(BuildContext context) {
    final (state, child) = _look();
    return ContentSwitcher(state: state, child: child);
  }

  /// What the week shows now, and which of its looks that is.
  (_WeekState, Widget) _look() {
    if (grid.hasError) {
      return (
        _WeekState.error,
        LoadError(message: "This week couldn't be loaded.", onRetry: onRetry),
      );
    }

    // While another week loads, the last one stays visible: no flash of a
    // skeleton on every click of an arrow.
    final value = grid.value;
    if (value == null) {
      return (_WeekState.loading, const WeekTimelineSkeleton());
    }
    if (value.isEmpty) {
      return (
        _WeekState.empty,
        EmptyWeek(weekStart: weekStart, onNewShift: onNewShift),
      );
    }
    return (
      _WeekState.loaded,
      WeekTimeline(
        grid: value,
        onShiftTap: onShiftTap,
        onAddShift: onAddShift,
        focus: focus,
      ),
    );
  }
}

/// Which of its looks the week has, for [ContentSwitcher].
enum _WeekState { loading, error, empty, loaded }
