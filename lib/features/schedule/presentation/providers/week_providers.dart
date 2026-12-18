import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/features/schedule/data/providers.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/presentation/providers/selected_week_provider.dart';

/// The selected week plus one day on each side: rest time must also be
/// checked between Sunday night and Monday morning.
({DateTime from, DateTime to}) _windowOf(DateTime weekStart) => (
  from: DateTime(weekStart.year, weekStart.month, weekStart.day - 1),
  to: DateTime(
    weekStart.year,
    weekStart.month,
    weekStart.day + 8, // 7 days plus one extra for rest time check
  ),
);

/// The shifts around the selected week; follows the week when it changes.
final weekShiftsProvider = StreamProvider<List<Shift>>((ref) {
  final window = _windowOf(ref.watch(selectedWeekProvider));
  return ref
      .watch(shiftRepositoryProvider)
      .watchBetween(window.from, window.to);
});

/// The absences around the selected week.
final weekAbsencesProvider = StreamProvider<List<Absence>>((ref) {
  final window = _windowOf(ref.watch(selectedWeekProvider));
  return ref
      .watch(absenceRepositoryProvider)
      .watchBetween(window.from, window.to);
});
