import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:shift_planner/core/database/app_database.dart';

/// A fresh, empty database in memory. Close it in `tearDown`.
AppDatabase openTestDatabase() {
  // Every test opens its own database on purpose.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}

/// Inserts a plain shop with [id], so rows that refer to it can be stored.
Future<void> insertTestLocation(AppDatabase db, {String id = 'loc1'}) {
  return db
      .into(db.locations)
      .insert(
        LocationsCompanion.insert(
          id: id,
          name: 'Location $id',
          type: 'shop',
          colorKey: 'blue',
        ),
      );
}

/// Inserts a baker with [id] at [locationId] (which must exist).
Future<void> insertTestPerson(
  AppDatabase db, {
  String id = 'p1',
  String locationId = 'loc1',
}) {
  return db
      .into(db.people)
      .insert(
        PeopleCompanion.insert(
          id: id,
          firstName: 'Test',
          lastName: id,
          jobFunction: 'baker',
          contractHours: 38,
          homeLocationId: locationId,
        ),
      );
}
