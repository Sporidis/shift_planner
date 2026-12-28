import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/locations/domain/entities/closure.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/domain/entities/opening_hours.dart';
import 'package:shift_planner/features/locations/domain/repositories/location_repository.dart';

/// A stand-in for the database: writes down every lead it is asked to set,
/// and answers [setLeadResult].
class RecordingLocationRepository implements LocationRepository {
  new({this.setLeadResult = const Ok(null)});

  final Result<void> setLeadResult;

  /// Every lead change, in order: the location and its new lead.
  final leadChanges = <({String locationId, String? personId})>[];

  @override
  Future<Result<void>> setLead(String locationId, String? personId) async {
    leadChanges.add((locationId: locationId, personId: personId));
    return setLeadResult;
  }

  // Nothing that uses this fake reads locations back.
  @override
  Stream<List<Location>> watchAll() => const Stream.empty();

  @override
  Stream<List<OpeningHours>> watchOpeningHours() => const Stream.empty();

  @override
  Stream<List<Closure>> watchClosures() => const Stream.empty();
}
