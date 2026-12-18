import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/core/database/database_provider.dart';
import 'package:shift_planner/features/locations/data/repositories/drift_location_repository.dart';
import 'package:shift_planner/features/locations/domain/repositories/location_repository.dart';

/// Where locations, opening hours and closures are stored.
final locationRepositoryProvider = Provider<LocationRepository>(
  (ref) => DriftLocationRepository(ref.watch(appDatabaseProvider)),
);
