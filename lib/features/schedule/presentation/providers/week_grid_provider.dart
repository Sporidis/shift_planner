import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/features/employees/presentation/providers/people_providers.dart';
import 'package:shift_planner/features/locations/presentation/providers/location_providers.dart';
import 'package:shift_planner/features/schedule/presentation/providers/schedule_context_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_issues_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_providers.dart';
import 'package:shift_planner/features/schedule/presentation/week_grid.dart';

/// The selected week, laid out for the timeline: the one thing the schedule
/// page watches.
final weekGridProvider = FutureProvider<WeekGrid>((ref) async {
  final context = ref.watch(scheduleContextProvider.future);
  final violations = ref.watch(weekIssuesProvider.future);
  return buildWeekGrid(await context, await violations);
});

/// Loads everything the schedule shows from the database again, e.g. after
/// an error.
void reloadSchedule(WidgetRef ref) => ref
  ..invalidate(allPeopleProvider)
  ..invalidate(locationsProvider)
  ..invalidate(openingHoursProvider)
  ..invalidate(closuresProvider)
  ..invalidate(weekShiftsProvider)
  ..invalidate(weekAbsencesProvider);
