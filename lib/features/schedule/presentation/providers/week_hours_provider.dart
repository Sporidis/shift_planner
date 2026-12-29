import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/features/schedule/domain/week_hours.dart';
import 'package:shift_planner/features/schedule/presentation/providers/selected_week_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_providers.dart';

/// The hours each person is planned in the selected week, by person id.
///
/// Straight from the shifts, without the rules or the timeline's layout:
/// for pages that only need the numbers, like Employees.
final weekHoursProvider = FutureProvider<Map<String, double>>((ref) async {
  final weekStart = ref.watch(selectedWeekProvider);
  final shifts = await ref.watch(weekShiftsProvider.future);
  return hoursByPerson(shiftsStartingInWeek(shifts, weekStart));
});
