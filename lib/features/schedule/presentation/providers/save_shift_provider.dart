import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/features/schedule/data/providers.dart';
import 'package:shift_planner/features/schedule/domain/use_cases/save_shift.dart';
import 'package:uuid/uuid.dart';

/// Saves what the shift dialog gives back, with a uuid for a new shift.
final saveShiftProvider = Provider<SaveShift>(
  (ref) => SaveShift(
    repository: ref.watch(shiftRepositoryProvider),
    newId: const Uuid().v4,
  ),
);
