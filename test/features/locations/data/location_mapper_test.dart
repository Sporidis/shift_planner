import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/locations/data/mappers/location_mapper.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  /// Stores [location] through the mapper and maps the row back.
  Future<Location> roundTrip(Location location) async {
    await db
        .into(db.locations)
        .insertOnConflictUpdate(locationToCompanion(location));
    final row = await (db.select(
      db.locations,
    )..where((l) => l.id.equals(location.id))).getSingle();
    return locationFromRow(row);
  }

  const shop = Location(
    id: 'loc1',
    name: 'Shop Centrum',
    type: LocationType.shop,
    color: LocationColor.teal,
  );

  test('a shop without a lead survives a round trip', () async {
    expect(await roundTrip(shop), shop);
  });

  test('a bakehouse keeps its type and color', () async {
    const bakehouse = Location(
      id: 'bake',
      name: 'Bakehouse',
      type: LocationType.bakehouse,
      color: LocationColor.amber,
    );

    expect(await roundTrip(bakehouse), bakehouse);
  });

  test('keeps the lead', () async {
    // The lead must exist first: people and locations refer to each other.
    await roundTrip(shop);
    await insertTestPerson(db);

    expect(await roundTrip(shop.assignLead('p1')), shop.assignLead('p1'));
  });

  test('saving after removeLead clears the lead', () async {
    await roundTrip(shop);
    await insertTestPerson(db);
    await roundTrip(shop.assignLead('p1'));

    final result = await roundTrip(shop.assignLead('p1').removeLead());

    expect(result.personInChargeId, isNull);
  });

  test('an unknown color falls back to slate', () {
    const row = LocationRow(
      id: 'loc1',
      name: 'Shop',
      type: 'shop',
      colorKey: 'orange',
    );

    expect(locationFromRow(row).color, LocationColor.slate);
  });

  test('an unknown type throws', () {
    const row = LocationRow(
      id: 'loc1',
      name: 'Shop',
      type: 'warehouse',
      colorKey: 'blue',
    );

    expect(() => locationFromRow(row), throwsArgumentError);
  });
}
