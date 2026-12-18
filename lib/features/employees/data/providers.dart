import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/core/database/database_provider.dart';
import 'package:shift_planner/features/employees/data/repositories/drift_person_repository.dart';
import 'package:shift_planner/features/employees/domain/repositories/person_repository.dart';

/// Where people are stored. Typed as the interface, so screens never
/// depend on drift and tests can swap in a fake.
final personRepositoryProvider = Provider<PersonRepository>(
  (ref) => DriftPersonRepository(ref.watch(appDatabaseProvider)),
);
