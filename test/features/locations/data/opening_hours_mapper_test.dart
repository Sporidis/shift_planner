import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/features/locations/data/opening_hours_mapper.dart';
import 'package:shift_planner/features/locations/domain/entities/opening_hours.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = openTestDatabase();
    await insertTestLocation(db);
  });
  tearDown(() => db.close());

  test('survives a round trip, minutes included', () async {
    const hours = OpeningHours(
      locationId: 'loc1',
      weekday: DateTime.tuesday,
      opensAt: Duration(hours: 7),
      closesAt: Duration(hours: 18, minutes: 30),
    );

    await db
        .into(db.openingHoursTable)
        .insert(openingHoursToCompanion(hours));
    final row = await db.select(db.openingHoursTable).getSingle();

    expect(row.opensAtMinutes, 420);
    expect(row.closesAtMinutes, 1110);
    expect(openingHoursFromRow(row), hours);
  });
}
