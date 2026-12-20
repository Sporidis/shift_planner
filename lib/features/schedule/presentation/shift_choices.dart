import 'package:intl/intl.dart';
import 'package:meta/meta.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/core/utils/dates.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/presentation/schedule_labels.dart';

/// Whether someone can still take a shift on a day. The person picker
/// groups people by it, in this order.
enum Availability { free, working, absent }

/// One person in the shift dialog's person picker, with what the manager
/// needs to choose: are they free that day, and how full is their week.
@immutable
final class PersonChoice {
  const new({
    required this.person,
    required this.availability,
    required this.status,
    required this.homeLocationName,
    required this.weekHours,
    this.leadColor,
  });

  final Person person;
  final Availability availability;

  /// "Free", "07-15 Gent" or "Exam": what they do that day.
  final String status;

  final String homeLocationName;

  /// What they are already planned for in the week.
  final Duration weekHours;

  /// The color of the location they lead, if any.
  final LocationColor? leadColor;
}

/// Everyone who can be planned, for a shift on [day] at [locationId]: free
/// people first, then those already working that day, then those absent.
/// Within each, people from that location come first, then people whose
/// job suits it, then by name.
List<PersonChoice> personChoices({
  required ScheduleContext schedule,
  required DateTime day,
  required String locationId,
}) {
  final location = schedule.locations[locationId];
  final weekShifts = schedule.shiftsInWeek.toList();

  PersonChoice choiceFor(Person person) {
    final absence = _absenceOn(schedule, person.id, day);
    final shiftsThatDay = [
      for (final shift in schedule.shifts)
        if (shift.personId == person.id && shift.day == day) shift,
    ]..sort((first, second) => first.start.compareTo(second.start));

    final (availability, status) = switch ((absence, shiftsThatDay)) {
      (final Absence absence, _) => (
        Availability.absent,
        absenceLabel(absence.type),
      ),
      (null, []) => (Availability.free, 'Free'),
      (null, final shifts) => (
        Availability.working,
        shifts.map((shift) => _shiftLabel(shift, schedule)).join(', '),
      ),
    };

    return PersonChoice(
      person: person,
      availability: availability,
      status: status,
      homeLocationName:
          schedule.locations[person.homeLocationId]?.name ??
          person.homeLocationId,
      weekHours: weekShifts
          .where((shift) => shift.personId == person.id)
          .fold(Duration.zero, (total, shift) => total + shift.duration),
      leadColor: [
        for (final led in schedule.locations.values)
          if (led.personInChargeId == person.id) led.color,
      ].firstOrNull,
    );
  }

  int closenessTo(Person person) {
    if (person.homeLocationId == locationId) return 0;
    final suitsJob =
        location != null &&
        location.isShop == (person.jobFunction == JobFunction.seller);
    return suitsJob ? 1 : 2;
  }

  int inPickerOrder(PersonChoice first, PersonChoice second) {
    final byAvailability = first.availability.index.compareTo(
      second.availability.index,
    );
    if (byAvailability != 0) return byAvailability;
    final byCloseness = closenessTo(first.person)
        .compareTo(closenessTo(second.person));
    if (byCloseness != 0) return byCloseness;
    return first.person.fullName.compareTo(second.person.fullName);
  }

  return [
    for (final person in schedule.people.values)
      if (person.isActive) choiceFor(person),
  ]..sort(inPickerOrder);
}

/// One day in the shift dialog's day picker, with what the manager should
/// see before choosing it.
@immutable
final class DayChoice {
  const new({
    required this.day,
    required this.isAbsent,
    required this.isClosed,
    required this.semanticLabel,
    this.workColor,
  });

  /// Midnight of the day.
  final DateTime day;

  /// The color of the location the person already works at that day, or
  /// `null` when they don't work.
  final LocationColor? workColor;

  /// The person is absent that day.
  final bool isAbsent;

  /// The chosen location is closed that day.
  final bool isClosed;

  /// The day in words, for screen readers, e.g. "Tuesday 15 December,
  /// works 07:00 to 15:00 in Gent".
  final String semanticLabel;
}

/// The days of [days] for [personId] at [locationId].
List<DayChoice> dayChoices({
  required ScheduleContext schedule,
  required String personId,
  required String locationId,
  required List<DateTime> days,
}) {
  final location = schedule.locations[locationId];

  DayChoice choiceFor(DateTime day) {
    final shiftsThatDay = [
      for (final shift in schedule.shifts)
        if (shift.personId == personId && shift.day == day) shift,
    ]..sort((first, second) => first.start.compareTo(second.start));
    final isAbsent = _absenceOn(schedule, personId, day) != null;
    final isClosed = location == null || !schedule.isOpen(location, day);

    return DayChoice(
      day: day,
      workColor: shiftsThatDay.isEmpty
          ? null
          : schedule.locations[shiftsThatDay.first.locationId]?.color,
      isAbsent: isAbsent,
      isClosed: isClosed,
      semanticLabel: [
        DateFormat('EEEE d MMMM').format(day),
        if (isAbsent) 'absent',
        for (final shift in shiftsThatDay) _worksLabel(shift, schedule),
        if (isClosed) '${location?.name ?? locationId} closed',
      ].join(', '),
    );
  }

  return [for (final day in days) choiceFor(day)];
}

/// The person's absence that covers part of [day], if any.
Absence? _absenceOn(ScheduleContext schedule, String personId, DateTime day) {
  final nextDay = DateTime(day.year, day.month, day.day + 1);
  return schedule.absences
      .where(
        (absence) =>
            absence.personId == personId &&
            absence.start.isBefore(nextDay) &&
            day.isBefore(absence.end),
      )
      .firstOrNull;
}

/// "07-15 Gent".
String _shiftLabel(Shift shift, ScheduleContext schedule) {
  final times = '${shortClockTime(shift.start)}-${shortClockTime(shift.end)}';
  final location = schedule.locations[shift.locationId]?.name;
  return location == null ? times : '$times $location';
}

/// "works 07:00 to 15:00 in Gent".
String _worksLabel(Shift shift, ScheduleContext schedule) =>
    'works ${clockTime(shift.start)} to ${clockTime(shift.end)}'
    '${_inLocation(shift, schedule)}';

/// " in Gent", or nothing when the location is unknown.
String _inLocation(Shift shift, ScheduleContext schedule) {
  final name = schedule.locations[shift.locationId]?.name;
  return name == null ? '' : ' in $name';
}
