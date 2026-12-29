import 'package:meta/meta.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/schedule/domain/entities/joined_shift.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/rules_engine.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';

/// A shift while it is being filled in: what the shift dialog edits.
///
/// Times are times of day on [day]. An end at or before the start runs into
/// the next day, like a night shift.
@immutable
final class ShiftDraft {
  const new({
    required this.personId,
    required this.locationId,
    required this.day,
    required this.startTime,
    required this.endTime,
    this.shiftId,
  });

  /// The usual shift for [person] on [day], as a starting point: bakers in
  /// the early morning, everyone else in the morning, at their home
  /// location.
  new suggested(Person person, DateTime date)
    : personId = person.id,
      locationId = person.homeLocationId,
      day = DateTime(date.year, date.month, date.day),
      startTime = Duration(hours: _isBaker(person) ? 4 : 7),
      endTime = Duration(hours: _isBaker(person) ? 12 : 13),
      shiftId = null;

  /// The draft of [shift], to edit it: same id, person, place and times.
  new of(Shift shift)
    : shiftId = shift.id,
      personId = shift.personId,
      locationId = shift.locationId,
      day = shift.day,
      startTime = shift.start.difference(shift.day),
      endTime = shift.end.difference(shift.day);

  static bool _isBaker(Person person) =>
      person.jobFunction == JobFunction.baker;

  /// The id a draft has while the rules check it: it is not saved yet.
  static const draftId = 'draft';

  final String personId;
  final String locationId;

  /// Midnight of the day the shift starts.
  final DateTime day;

  final Duration startTime;
  final Duration endTime;

  DateTime get start => _onDay(startTime, extraDays: 0);

  DateTime get end => _onDay(endTime, extraDays: endTime > startTime ? 0 : 1);

  Duration get duration => end.difference(start);

  /// The id of the shift being edited, or `null` for a new one.
  final String? shiftId;

  /// Whether this is a new shift, not one already in the schedule.
  bool get isNew => shiftId == null;

  /// The shift this draft describes: with its own id when it is being
  /// edited, [draftId] while it is new.
  Shift toShift() => Shift(
    id: shiftId ?? draftId,
    personId: personId,
    locationId: locationId,
    start: start,
    end: end,
  );

  ShiftDraft copyWith({
    String? personId,
    String? locationId,
    DateTime? day,
    Duration? startTime,
    Duration? endTime,
    String? shiftId,
  }) => ShiftDraft(
    personId: personId ?? this.personId,
    locationId: locationId ?? this.locationId,
    day: day ?? this.day,
    startTime: startTime ?? this.startTime,
    endTime: endTime ?? this.endTime,
    shiftId: shiftId ?? this.shiftId,
  );

  /// [time] of day, [extraDays] after [day]. Built from the calendar date,
  /// so a clock change can't move it.
  DateTime _onDay(Duration time, {required int extraDays}) =>
      DateTime(day.year, day.month, day.day + extraDays, 0, time.inMinutes);

  @override
  bool operator ==(Object other) =>
      other is ShiftDraft &&
      other.personId == personId &&
      other.locationId == locationId &&
      other.day == day &&
      other.startTime == startTime &&
      other.endTime == endTime &&
      other.shiftId == shiftId;

  @override
  int get hashCode =>
      Object.hash(personId, locationId, day, startTime, endTime, shiftId);
}

/// What the rules say about a draft, before it is saved.
@immutable
final class DraftCheck {
  const new(
    this.violations, {
    required this.joined,
    required this.checkedContext,
  });

  final List<RuleViolation> violations;

  /// The schedule as the rules judged it: with the joined shift in it. The
  /// messages look up names, days and shifts here.
  final ScheduleContext checkedContext;

  /// The draft as it will be saved: joined with the shifts it touches.
  final JoinedShift joined;

  /// Rules that stop the shift from being saved.
  List<RuleViolation> get blocking => [
    for (final violation in violations)
      if (violation.severity == Severity.block) violation,
  ];

  /// Rules the manager may knowingly break.
  List<RuleViolation> get warnings => [
    for (final violation in violations)
      if (violation.severity == Severity.warn) violation,
  ];

  bool get canSave => blocking.isEmpty;
}

/// Runs the rules over [draft] as if it were already in [context]'s week.
///
/// The draft is first joined with the shifts it touches, so the rules judge
/// the shift as it will be saved. Keeps what is about that shift, plus this
/// person going over their contract: the week's other problems are not the
/// dialog's business.
///
/// Runs often, on every move of the time slider: so it checks that one
/// shift, not every shift of the week, and only then the week rules.
DraftCheck checkDraft(
  ShiftDraft draft,
  ScheduleContext context,
  RulesEngine engine,
) {
  final draftShift = draft.toShift();
  final joined = joinTouchingShifts(
    draftShift,
    context.shiftsOfSamePerson(draftShift),
    keepOwnId: !draft.isNew,
  );
  final checkedContext = context.withShift(
    joined.shift,
    replacing: joined.replacedIds,
  );
  return DraftCheck(
    [
      ...engine.checkShift(joined.shift, checkedContext),
      // From the week rules, the same as before: what is about this shift,
      // and this person going over their contract.
      for (final violation in engine.checkWeekRules(checkedContext))
        if (violation.shiftId == joined.shift.id ||
            (violation.rule == RuleId.overContract &&
                violation.personId == draft.personId))
          violation,
    ],
    joined: joined,
    checkedContext: checkedContext,
  );
}
