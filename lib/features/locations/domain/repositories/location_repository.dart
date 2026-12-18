import 'package:shift_planner/features/locations/domain/entities/closure.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/domain/entities/opening_hours.dart';

/// Where locations and their hours are stored. Read-only in V1: managing
/// locations is a V2 story (US16).
abstract interface class LocationRepository {
  /// All locations, sorted by name. Emits again after every change.
  Stream<List<Location>> watchAll();

  /// Opening hours of every location. A missing weekday means closed.
  Stream<List<OpeningHours>> watchOpeningHours();

  /// Every closure day of every location.
  Stream<List<Closure>> watchClosures();
}
