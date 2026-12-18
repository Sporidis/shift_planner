import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/core/database/database_provider.dart';
import 'package:shift_planner/features/schedule/data/repositories/drift_absence_repository.dart';
import 'package:shift_planner/features/schedule/data/repositories/drift_shift_repository.dart';
import 'package:shift_planner/features/schedule/domain/repositories/absence_repository.dart';
import 'package:shift_planner/features/schedule/domain/repositories/shift_repository.dart';

/// Where shifts are stored.
final shiftRepositoryProvider = Provider<ShiftRepository>(
  (ref) => DriftShiftRepository(ref.watch(appDatabaseProvider)),
);

/// Where absences are stored.
final absenceRepositoryProvider = Provider<AbsenceRepository>(
  (ref) => DriftAbsenceRepository(ref.watch(appDatabaseProvider)),
);
