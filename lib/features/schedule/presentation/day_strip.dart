import 'package:meta/meta.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/core/utils/dates.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/presentation/shift_draft.dart';

/// How a bar in the day strip is drawn.
enum StripBarKind {
  /// A shift already in the schedule.
  existing,

  /// The person's existing shift that the draft overlaps.
  conflicting,

  /// The shift being filled in.
  draft,

  /// The shift being filled in, while a blocking rule stops saving it.
  blockedDraft,
}

/// One shift in the day strip.
@immutable
final class StripBar {
  const new({
    required this.start,
    required this.end,
    required this.color,
    required this.kind,
    this.otherLocationName,
    this.lane = 0,
  });

  final DateTime start;
  final DateTime end;

  /// The color of the shift's location.
  final LocationColor color;

  final StripBarKind kind;

  /// The location's name when it is not the strip's location, e.g. when
  /// the person works the morning in another shop.
  final String? otherLocationName;

  /// 0 for the top line, 1 below it: an overlapping draft goes under the
  /// shift it overlaps, so both stay readable.
  final int lane;

  bool get isDraft =>
      kind == StripBarKind.draft || kind == StripBarKind.blockedDraft;
}

/// One person's line in the day strip.
@immutable
final class StripRow {
  const new({
    required this.name,
    required this.bars,
    required this.semanticLabel,
    this.isDraftPerson = false,
  });

  /// First name.
  final String name;

  final List<StripBar> bars;

  /// The row in words, for screen readers.
  final String semanticLabel;

  /// The person the shift is for: their row comes first and stands out.
  final bool isDraftPerson;

  /// How many lines of bars the row needs.
  int get lanes => bars.any((bar) => bar.lane > 0) ? 2 : 1;
}

/// The draft's day at its location, with everyone's shifts, so the manager
/// sees a clash instead of reading about it.
@immutable
final class DayStrip {
  const new({
    required this.day,
    required this.locationName,
    required this.rows,
    this.openingHours,
  });

  /// Midnight of the draft's day.
  final DateTime day;
  final String locationName;

  /// The draft's person first, then everyone else working here that day.
  final List<StripRow> rows;

  /// From and until when the location is open that day; `null` when it is
  /// closed.
  final ({Duration opensAt, Duration closesAt})? openingHours;

  /// Whether nobody else works at the location that day.
  bool get isAlone => rows.length == 1;
}

/// Builds the day strip for [check]: the draft as it will be saved, in the
/// schedule the rules judged.
DayStrip buildDayStrip(DraftCheck check) {
  final context = check.checkedContext;
  final draftShift = check.joined.shift;
  final location = context.locations[draftShift.locationId];

  final sameDayShifts = [
    for (final shift in context.shifts)
      if (shift.day == draftShift.day && shift.id != draftShift.id) shift,
  ]..sort((first, second) => first.start.compareTo(second.start));

  LocationColor colorOf(Shift shift) =>
      context.locations[shift.locationId]?.color ?? LocationColor.slate;

  StripBar barOf(Shift shift, StripBarKind kind, {int lane = 0}) => StripBar(
    start: shift.start,
    end: shift.end,
    color: colorOf(shift),
    kind: kind,
    lane: lane,
    otherLocationName: shift.locationId == draftShift.locationId
        ? null
        : context.locations[shift.locationId]?.name,
  );

  String timesOf(Shift shift) =>
      '${clockTime(shift.start)} to ${clockTime(shift.end)}';

  // The draft's person: their other shifts that day, and the draft.
  final ownShifts = [
    for (final shift in sameDayShifts)
      if (shift.personId == draftShift.personId) shift,
  ];
  final hasClash = ownShifts.any(draftShift.overlaps);
  final draftName =
      context.people[draftShift.personId]?.firstName ?? draftShift.personId;
  final draftRow = StripRow(
    name: draftName,
    isDraftPerson: true,
    bars: [
      for (final shift in ownShifts)
        barOf(
          shift,
          draftShift.overlaps(shift)
              ? StripBarKind.conflicting
              : StripBarKind.existing,
        ),
      barOf(
        draftShift,
        check.canSave ? StripBarKind.draft : StripBarKind.blockedDraft,
        lane: hasClash ? 1 : 0,
      ),
    ],
    semanticLabel: [
      '$draftName: new shift ${timesOf(draftShift)}',
      for (final shift in ownShifts) 'already works ${timesOf(shift)}',
    ].join(', '),
  );

  // Everyone else at this location that day, by their first start.
  final colleagueIds = <String>{
    for (final shift in sameDayShifts)
      if (shift.locationId == draftShift.locationId &&
          shift.personId != draftShift.personId)
        shift.personId,
  };
  StripRow colleagueRow(String personId) {
    final name = context.people[personId]?.firstName ?? personId;
    final shifts = [
      for (final shift in sameDayShifts)
        if (shift.personId == personId &&
            shift.locationId == draftShift.locationId)
          shift,
    ];
    return StripRow(
      name: name,
      bars: [for (final shift in shifts) barOf(shift, StripBarKind.existing)],
      semanticLabel: '$name: ${shifts.map(timesOf).join(', ')}',
    );
  }

  final todaysHours =
      location == null || !context.isOpen(location, draftShift.day)
      ? null
      : context.openingHours
            .where(
              (openingHours) =>
                  openingHours.locationId == location.id &&
                  openingHours.weekday == draftShift.day.weekday,
            )
            .firstOrNull;

  return DayStrip(
    day: draftShift.day,
    locationName: location?.name ?? draftShift.locationId,
    rows: [draftRow, ...colleagueIds.map(colleagueRow)],
    openingHours: todaysHours == null
        ? null
        : (opensAt: todaysHours.opensAt, closesAt: todaysHours.closesAt),
  );
}
