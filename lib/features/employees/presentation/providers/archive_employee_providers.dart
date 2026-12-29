import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/features/employees/data/providers.dart';
import 'package:shift_planner/features/employees/domain/use_cases/archive_employee.dart';
import 'package:shift_planner/features/employees/domain/use_cases/restore_employee.dart';
import 'package:shift_planner/features/locations/data/providers.dart';

/// Archives someone from the employee dialog, at the current time.
final archiveEmployeeProvider = Provider<ArchiveEmployee>(
  (ref) => ArchiveEmployee(
    people: ref.watch(personRepositoryProvider),
    locations: ref.watch(locationRepositoryProvider),
    now: DateTime.now,
  ),
);

/// Brings someone back: Undo after archiving, or Restore in the archived
/// list.
final restoreEmployeeProvider = Provider<RestoreEmployee>(
  (ref) => RestoreEmployee(
    people: ref.watch(personRepositoryProvider),
    locations: ref.watch(locationRepositoryProvider),
  ),
);
