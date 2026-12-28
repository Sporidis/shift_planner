import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/features/schedule/data/providers.dart';
import 'package:shift_planner/features/schedule/domain/use_cases/delete_shift.dart';

/// Deletes a shift the manager chose to delete in the shift dialog.
final deleteShiftProvider = Provider<DeleteShift>(
  (ref) => DeleteShift(repository: ref.watch(shiftRepositoryProvider)),
);
