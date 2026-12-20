import 'package:meta/meta.dart';
import 'package:shift_planner/core/utils/dates.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rest_time_rule.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/rules/violation_detail.dart';
import 'package:shift_planner/features/schedule/presentation/shift_draft.dart';

/// A change to the draft that solves one problem, one tap away. It only
/// fills in the form: the manager still saves.
@immutable
final class ShiftFix {
  const new({required this.label, required this.draft});

  /// What the button says, e.g. "Extend Tom's shift to 17:00".
  final String label;

  /// The draft with the fix in it.
  final ShiftDraft draft;
}

/// The fixes for [violation] of [draft] in [schedule].
///
/// A fix keeps the same person and day, and is only offered when the rules
/// agree: with it, the draft breaks no blocking rule and no longer breaks
/// this one. Empty when there is no such answer, or no obvious one.
List<ShiftFix> fixesFor(
  RuleViolation violation, {
  required ShiftDraft draft,
  required ScheduleContext schedule,
  required RulesEngine engine,
}) {
  final finder = _FixFinder(
    violation: violation,
    draft: draft,
    schedule: schedule,
    engine: engine,
  );
  return switch ((violation.rule, violation.detail)) {
    (RuleId.overlap, ConflictingShift(:final shift)) => [
      ?finder.besideShift(shift, after: true),
      ?finder.besideShift(shift, after: false),
    ],
    (
      RuleId.shiftLength || RuleId.workingDay,
      TimeLimit(:final actual, :final limit),
    ) =>
      [?finder.withLength(draft.duration + limit - actual)],
    (RuleId.restTime, ConflictingShift(:final shift)) => [
      ?finder.withRestFrom(shift),
    ],
    (RuleId.functionMismatch, _) => [?finder.atUsualLocation()],
    _ => const [],
  };
}

/// Works out the fixes for one violation of one draft.
final class _FixFinder {
  const new({
    required this.violation,
    required this.draft,
    required this.schedule,
    required this.engine,
  });

  final RuleViolation violation;
  final ShiftDraft draft;
  final ScheduleContext schedule;
  final RulesEngine engine;

  /// "Tom's", or "the" when the person is unknown.
  String get _owner {
    final firstName = schedule.people[draft.personId]?.firstName;
    return firstName == null ? 'the' : "$firstName's";
  }

  /// The draft moved right after [conflictingShift] (or right before it),
  /// as long as it can be while the rules agree: the longest that still
  /// fits the 10 h day, the shift length and the opening hours.
  ShiftFix? besideShift(Shift conflictingShift, {required bool after}) {
    final edge = (after ? conflictingShift.end : conflictingShift.start)
        .difference(draft.day);
    const step = Duration(minutes: 30);

    for (var length = draft.duration; length >= step; length -= step) {
      final candidate = after
          ? draft.copyWith(startTime: edge, endTime: edge + length)
          : draft.copyWith(startTime: edge - length, endTime: edge);
      if (_onDraftDay(candidate) && _solves(candidate)) {
        return ShiftFix(label: _timeLabel(candidate), draft: candidate);
      }
    }
    return null;
  }

  /// The draft with the same start and [length], or, when that runs past
  /// closing, ending at closing.
  ShiftFix? withLength(Duration length) {
    var candidate = draft.copyWith(endTime: draft.startTime + length);
    final closing = _openingHours?.closesAt;
    if (closing != null && candidate.endTime > closing) {
      candidate = draft.copyWith(startTime: closing - length, endTime: closing);
    }
    if (!_onDraftDay(candidate) || !_solves(candidate)) return null;
    return ShiftFix(label: _timeLabel(candidate), draft: candidate);
  }

  /// The draft starting [RestTimeRule.minRest] after [neighbourShift], or
  /// ending that long before it.
  ShiftFix? withRestFrom(Shift neighbourShift) {
    final isBefore = neighbourShift.start.isBefore(draft.start);
    final candidate = isBefore
        ? draft.copyWith(
            startTime: neighbourShift.end
                .add(RestTimeRule.minRest)
                .difference(draft.day),
          )
        : draft.copyWith(
            endTime: neighbourShift.start
                .subtract(RestTimeRule.minRest)
                .difference(draft.day),
          );
    if (!_onDraftDay(candidate) || !_solves(candidate)) return null;
    return ShiftFix(
      label: isBefore
          ? 'Start at ${clockTimeOf(candidate.startTime)}'
          : 'End at ${clockTimeOf(candidate.endTime)}',
      draft: candidate,
    );
  }

  /// The draft at the kind of location the person's job belongs to: the
  /// bakehouse for a baker, their home shop for sales staff.
  ShiftFix? atUsualLocation() {
    final person = schedule.people[draft.personId];
    if (person == null) return null;

    final usual = switch (person.jobFunction) {
      JobFunction.baker =>
        schedule.locations.values
            .where((location) => location.type == LocationType.bakehouse)
            .firstOrNull,
      JobFunction.seller => switch (schedule.locations[person.homeLocationId]) {
        final home? when home.isShop => home,
        _ =>
          schedule.locations.values
              .where((location) => location.isShop)
              .firstOrNull,
      },
    };
    if (usual == null) return null;

    final candidate = draft.copyWith(locationId: usual.id);
    if (!_solves(candidate)) return null;
    return ShiftFix(label: 'Use ${usual.name}', draft: candidate);
  }

  /// With [candidate], no blocking rule is broken, this rule no longer is,
  /// and the shift stays inside the shop's opening hours that day.
  bool _solves(ShiftDraft candidate) {
    final check = checkDraft(candidate, schedule, engine);
    return check.canSave &&
        !check.violations.any((found) => found.rule == violation.rule) &&
        _withinOpeningHours(candidate);
  }

  /// Starts and ends on the draft's own day: a fix never moves it to
  /// another one.
  bool _onDraftDay(ShiftDraft candidate) =>
      candidate.startTime >= Duration.zero &&
      candidate.endTime > candidate.startTime &&
      candidate.endTime <= const Duration(days: 1);

  bool _withinOpeningHours(ShiftDraft candidate) {
    final location = schedule.locations[candidate.locationId];
    if (location == null || !location.isShop) return true;
    final hours = _openingHoursAt(candidate.locationId);
    // No known hours that day: nothing to stay inside.
    if (hours == null) return true;
    return candidate.startTime >= hours.opensAt &&
        candidate.endTime <= hours.closesAt;
  }

  ({Duration opensAt, Duration closesAt})? get _openingHours =>
      _openingHoursAt(draft.locationId);

  ({Duration opensAt, Duration closesAt})? _openingHoursAt(String locationId) {
    final location = schedule.locations[locationId];
    if (location == null || !schedule.isOpen(location, draft.day)) return null;
    final hours = schedule.openingHours
        .where(
          (hours) =>
              hours.locationId == locationId &&
              hours.weekday == draft.day.weekday,
        )
        .firstOrNull;
    return hours == null
        ? null
        : (opensAt: hours.opensAt, closesAt: hours.closesAt);
  }

  /// "Extend Tom's shift to 17:00" when the fix joins a shift, else
  /// "Make it 15:00-18:00".
  String _timeLabel(ShiftDraft candidate) {
    final joined = checkDraft(candidate, schedule, engine).joined;
    if (!joined.isJoined) {
      return 'Make it ${clockTimeOf(candidate.startTime)}-'
          '${clockTimeOf(candidate.endTime)}';
    }
    final extendsLater = joined.joinedShifts.first.start.isBefore(
      candidate.start,
    );
    return extendsLater
        ? 'Extend $_owner shift to ${clockTime(joined.shift.end)}'
        : 'Start $_owner shift at ${clockTime(joined.shift.start)}';
  }
}
