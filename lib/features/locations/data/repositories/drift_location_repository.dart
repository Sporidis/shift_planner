import 'package:drift/drift.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/features/locations/data/mappers/closure_mapper.dart';
import 'package:shift_planner/features/locations/data/mappers/location_mapper.dart';
import 'package:shift_planner/features/locations/data/mappers/opening_hours_mapper.dart';
import 'package:shift_planner/features/locations/domain/entities/closure.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/domain/entities/opening_hours.dart';
import 'package:shift_planner/features/locations/domain/repositories/location_repository.dart';

/// The drift version of [LocationRepository].
final class DriftLocationRepository implements LocationRepository {
  const new(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Location>> watchAll() {
    final query = _db.select(_db.locations)
      ..orderBy([(l) => OrderingTerm(expression: l.name)]);
    return query.watch().map((rows) => rows.map(locationFromRow).toList());
  }

  @override
  Stream<List<OpeningHours>> watchOpeningHours() {
    final query = _db.select(_db.openingHoursTable)
      ..orderBy([
        (h) => OrderingTerm(expression: h.locationId),
        (h) => OrderingTerm(expression: h.weekday),
      ]);
    return query.watch().map((rows) => rows.map(openingHoursFromRow).toList());
  }

  @override
  Stream<List<Closure>> watchClosures() {
    final query = _db.select(_db.closures)
      ..orderBy([
        (c) => OrderingTerm(expression: c.locationId),
        (c) => OrderingTerm(expression: c.date),
      ]);
    return query.watch().map((rows) => rows.map(closureFromRow).toList());
  }
}
