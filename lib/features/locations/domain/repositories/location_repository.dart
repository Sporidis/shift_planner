import 'package:shift_planner/features/locations/domain/entities/closure.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/domain/entities/opening_hours.dart';

abstract interface class LocationRepository {
  Stream<List<Location>> watchLocations();
  Stream<List<OpeningHours>> watchOpeningHours();
  Stream<List<Closure>> watchClosures();
}
