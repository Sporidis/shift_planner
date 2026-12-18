import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/features/employees/presentation/providers/people_providers.dart';
import 'package:shift_planner/features/locations/presentation/providers/location_providers.dart';
import 'package:shift_planner/features/schedule/domain/rules/schedule_context.dart';
import 'package:shift_planner/features/schedule/presentation/providers/selected_week_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_providers.dart';

/// Everything the rules need for the selected week, rebuilt whenever any
/// of it changes in the database.
final scheduleContextProvider = FutureProvider<ScheduleContext>((ref) async {
  final weekStart = ref.watch(selectedWeekProvider);
  final (people, locations, openingHours, closures, shifts, absences) = await (
    ref.watch(allPeopleProvider.future),
    ref.watch(locationsProvider.future),
    ref.watch(openingHoursProvider.future),
    ref.watch(closuresProvider.future),
    ref.watch(weekShiftsProvider.future),
    ref.watch(weekAbsencesProvider.future),
  ).wait;

  return ScheduleContext(
    weekStart: weekStart,
    people: {for (final person in people) person.id: person},
    locations: {for (final location in locations) location.id: location},
    openingHours: openingHours,
    closures: closures,
    shifts: shifts,
    absences: absences,
  );
});
