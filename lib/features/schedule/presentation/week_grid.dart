import 'package:meta/meta.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/rule_violation.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/domain/week_hours.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_labels.dart';

/// Whether a shop has sales staff on a day.
enum Coverage { covered, gap, closed }

/// One shop's coverage on one day.
typedef ShopCoverage = ({String name, LocationColor color, Coverage coverage});

/// Everything the week timeline shows, already sorted and counted:
/// the screen only has to lay it out.
@immutable
final class WeekGrid {
  const new({
    required this.weekStart,
    required this.days,
    required this.groups,
    required this.locations,
    this.issues = const [],
  });

  final DateTime weekStart;

  /// Monday to Sunday: the header above each day column.
  final List<GridDay> days;

  /// One block per home location, in the order they are shown.
  final List<GridGroup> groups;

  /// Every location by id: a shift can be outside its person's home group.
  final Map<String, Location> locations;

  /// Everything wrong in the week, for the header's count and the issues
  /// panel.
  final List<GridIssue> issues;

  /// No shifts this week: the screen shows EmptyWeek instead.
  bool get isEmpty =>
      groups.every((group) => group.rows.every((row) => row.isEmpty));
}

/// One problem in the week: what the rules found, and the words that
/// explain it.
@immutable
final class GridIssue {
  const new({
    required this.violation,
    required this.context,
    required this.message,
  });

  /// What it is about: a shift, a person or a shop on a day.
  final RuleViolation violation;

  /// When and who: "Wed 16 · Lien".
  final String context;

  /// "Lien is a student and normally works weekends only."
  final String message;
}

/// One day column's header.
@immutable
final class GridDay {
  const new({required this.date, required this.coverage});

  final DateTime date;

  /// One entry per shop, for the dots in DayHeader.
  final List<ShopCoverage> coverage;
}

/// The people whose home is one location.
@immutable
final class GridGroup {
  const new({required this.location, required this.rows, this.leadName});

  final Location location;

  /// First name of the location's lead, if it has one.
  final String? leadName;

  /// The lead first, then by name.
  final List<GridRow> rows;
}

/// One person's week.
@immutable
final class GridRow {
  const new({
    required this.person,
    required this.scheduledHours,
    required this.days,
    this.leadColor,
  });

  final Person person;

  /// Hours of the shifts that start inside the week.
  final double scheduledHours;

  /// Set when this person leads a location: colors their avatar and badge.
  final LocationColor? leadColor;

  /// Monday to Sunday, always 7.
  final List<GridCell> days;

  bool get isEmpty => days.every((day) => day.shifts.isEmpty);
}

/// One person on one day.
@immutable
final class GridCell {
  const new({
    this.shifts = const [],
    this.violations = const {},
    this.warnings = const {},
    this.absence,
  });

  final List<Shift> shifts;

  /// The rules each shift breaks, by shift id. Only shifts with a problem
  /// are in here.
  final Map<String, List<RuleViolation>> violations;

  /// The same problems as [violations], as sentences to show: "Lien is a
  /// student and normally works weekends only." Worked out here, where the
  /// schedule is known, so the timeline only has to show them.
  final Map<String, List<String>> warnings;

  final Absence? absence;
}

/// Shops first, then the bakehouse, each by name: the order the schedule
/// shows locations in, in the timeline and the shift dialog.
List<Location> locationsInOrder(Iterable<Location> locations) {
  int byName(Location a, Location b) => a.name.compareTo(b.name);
  return [
    ...locations.where((location) => location.isShop).toList()..sort(byName),
    ...locations.where((location) => !location.isShop).toList()..sort(byName),
  ];
}

/// Turns the week's data and the rules' findings into what the timeline
/// shows.
///
/// Pure Dart, no widgets or providers: every choice in here (who gets a
/// row, in which order, which dot is a gap) is a plain unit test.
WeekGrid buildWeekGrid(
  ScheduleContext context,
  List<RuleViolation> violations,
) => _WeekGridBuilder(context, violations).build();

/// Builds one [WeekGrid]. Each question the grid answers has its own method.
///
/// The lookups are `late final`: worked out the first time they are needed,
/// then kept.
class _WeekGridBuilder {
  new(this.context, this.violations);

  final ScheduleContext context;
  final List<RuleViolation> violations;

  WeekGrid build() => WeekGrid(
    weekStart: _weekStart,
    locations: context.locations,
    days: [for (final date in _dates) _dayOf(date)],
    groups: [
      for (final location in _orderedLocations)
        if (_peopleIn(location).isNotEmpty) _groupOf(location),
    ],
    issues: [
      for (final violation in _issuesInOrder)
        GridIssue(
          violation: violation,
          context: issueContextLabel(violation, context),
          message: violationMessage(violation, context),
        ),
    ],
  );

  // Issues -------------------------------------------------------------

  /// What to fix first comes first: blocking problems before warnings, and
  /// within those by day; problems with the whole week last.
  late final List<RuleViolation> _issuesInOrder = violations.toList()
    ..sort((first, second) {
      final bySeverity = first.severity.index.compareTo(second.severity.index);
      if (bySeverity != 0) return bySeverity;
      final firstDay = _dayOfIssue(first);
      final secondDay = _dayOfIssue(second);
      if (firstDay == null || secondDay == null) {
        return (firstDay == null ? 1 : 0) - (secondDay == null ? 1 : 0);
      }
      return firstDay.compareTo(secondDay);
    });

  /// The day an issue is on: its shift's start, or its own date.
  DateTime? _dayOfIssue(RuleViolation violation) =>
      _shifts
          .where((shift) => shift.id == violation.shiftId)
          .firstOrNull
          ?.start ??
      violation.date;

  // The week -----------------------------------------------------------

  late final DateTime _weekStart =
      context.weekStart ??
      (throw ArgumentError('A week grid needs a weekStart.'));

  /// Monday to Sunday.
  late final List<DateTime> _dates = [
    for (var i = 0; i < DateTime.daysPerWeek; i++)
      DateTime(_weekStart.year, _weekStart.month, _weekStart.day + i),
  ];

  /// Only the week itself: the extra days in the context are there for the
  /// rules, not to be shown.
  late final List<Shift> _shifts = context.shiftsInWeek.toList()
    ..sort((a, b) => a.start.compareTo(b.start));

  // Locations ----------------------------------------------------------

  late final List<Location> _orderedLocations = locationsInOrder(
    context.locations.values,
  );

  late final List<Location> _shops = [
    for (final location in _orderedLocations)
      if (location.isShop) location,
  ];

  // Groups and rows ----------------------------------------------------

  GridGroup _groupOf(Location location) {
    final lead = context.people[location.personInChargeId];
    return GridGroup(
      location: location,
      leadName: lead?.firstName,
      rows: [for (final person in _peopleIn(location)) _rowOf(person)],
    );
  }

  /// Everyone whose home is [location]: the lead first, then by name.
  List<Person> _peopleIn(Location location) {
    bool leads(Person person) => person.id == location.personInChargeId;

    final people =
        context.people.values
            .where((person) => person.homeLocationId == location.id)
            .where(_isShown)
            .toList()
          ..sort((a, b) {
            if (leads(a) != leads(b)) return leads(a) ? -1 : 1;
            return a.fullName.compareTo(b.fullName);
          });
    return people;
  }

  /// Active people always; archived people only in a week they worked.
  bool _isShown(Person person) => person.isActive || _hasShifts(person);

  bool _hasShifts(Person person) =>
      _shifts.any((shift) => shift.personId == person.id);

  GridRow _rowOf(Person person) => GridRow(
    person: person,
    leadColor: _locationLedBy(person)?.color,
    scheduledHours: _hoursOf(person),
    days: [for (final date in _dates) _cellOf(person, date)],
  );

  Location? _locationLedBy(Person person) => context.locations.values
      .where((location) => location.personInChargeId == person.id)
      .firstOrNull;

  /// Everyone's hours this week, added up once for all rows.
  late final Map<String, double> _hoursByPerson = hoursByPerson(_shifts);

  double _hoursOf(Person person) => _hoursByPerson[person.id] ?? 0;

  // Cells --------------------------------------------------------------

  GridCell _cellOf(Person person, DateTime date) {
    final shifts = _shifts
        .where((shift) => shift.personId == person.id)
        .where((shift) => _isSameDay(shift.start, date))
        .toList();

    return GridCell(
      shifts: shifts,
      violations: {
        for (final shift in shifts)
          if (_violationsOf(shift).isNotEmpty) shift.id: _violationsOf(shift),
      },
      warnings: {
        for (final shift in shifts)
          if (_violationsOf(shift).isNotEmpty)
            shift.id: [
              for (final violation in _violationsOf(shift))
                violationMessage(violation, context),
            ],
      },
      absence: _absenceOn(person, date),
    );
  }

  List<RuleViolation> _violationsOf(Shift shift) =>
      violations.where((violation) => violation.shiftId == shift.id).toList();

  /// Any absence that covers part of [date], like the absence repository.
  Absence? _absenceOn(Person person, DateTime date) {
    final nextDate = DateTime(date.year, date.month, date.day + 1);
    return context.absences
        .where((absence) => absence.personId == person.id)
        .where((absence) => absence.start.isBefore(nextDate))
        .where((absence) => absence.end.isAfter(date))
        .firstOrNull;
  }

  // Day headers --------------------------------------------------------

  GridDay _dayOf(DateTime date) => GridDay(
    date: date,
    coverage: [
      for (final shop in _shops)
        (name: shop.name, color: shop.color, coverage: _coverageOf(shop, date)),
    ],
  );

  Coverage _coverageOf(Location shop, DateTime date) {
    if (!context.isOpen(shop, date)) return Coverage.closed;
    if (_hasGap(shop, date)) return Coverage.gap;
    return Coverage.covered;
  }

  /// Whether the rules found no sales staff in [shop] on [date].
  bool _hasGap(Location shop, DateTime date) => violations.any(
    (violation) =>
        violation.rule == RuleId.noSellerCoverage &&
        violation.locationId == shop.id &&
        violation.date == date,
  );

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
