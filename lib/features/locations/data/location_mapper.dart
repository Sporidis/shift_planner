import 'package:drift/drift.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';

/// A database row as a domain [Location].
///
/// An unknown color falls back to slate; an unknown type throws an
/// [ArgumentError].
Location locationFromRow(LocationRow row) => Location(
  id: row.id,
  name: row.name,
  type: LocationType.values.byName(row.type),
  color: LocationColor.fromKey(row.colorKey),
  personInChargeId: row.personInChargeId,
);

/// A [Location] as the values to insert or update in the database.
///
/// `personInChargeId` is always written, also when null, so saving a
/// location after `removeLead()` clears the lead.
LocationsCompanion locationToCompanion(Location location) =>
    LocationsCompanion.insert(
      id: location.id,
      name: location.name,
      type: location.type.name,
      colorKey: location.color.name,
      personInChargeId: Value(location.personInChargeId),
    );
