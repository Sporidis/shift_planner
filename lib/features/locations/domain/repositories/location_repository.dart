import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/locations/domain/entities/closure.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/domain/entities/opening_hours.dart';

/// Where locations and their hours are stored. Read-only in V1, except for
/// who leads a shop: managing locations is a V2 story (US16).
abstract interface class LocationRepository {
  /// All locations, sorted by name. Emits again after every change.
  Stream<List<Location>> watchAll();

  /// Opening hours of every location. A missing weekday means closed.
  Stream<List<OpeningHours>> watchOpeningHours();

  /// Every closure day of every location.
  Stream<List<Closure>> watchClosures();

  /// Makes the person with [personId] the lead of the location with
  /// [locationId], or leaves it without a lead when [personId] is `null`.
  ///
  /// Fails with [NotFound] when no location has that id, and with
  /// [Conflict] when the person does not exist.
  Future<Result<void>> setLead(String locationId, String? personId);
}
