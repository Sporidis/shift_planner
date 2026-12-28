import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/features/employees/data/providers.dart';
import 'package:shift_planner/features/employees/domain/use_cases/save_employee.dart';
import 'package:shift_planner/features/locations/data/providers.dart';
import 'package:uuid/uuid.dart';

/// Saves what the employee dialog gives back, with a uuid for a new one.
final saveEmployeeProvider = Provider<SaveEmployee>(
  (ref) => SaveEmployee(
    people: ref.watch(personRepositoryProvider),
    locations: ref.watch(locationRepositoryProvider),
    newId: const Uuid().v4,
  ),
);
