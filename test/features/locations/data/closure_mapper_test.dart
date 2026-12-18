import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/features/locations/data/mappers/closure_mapper.dart';
import 'package:shift_planner/features/locations/domain/entities/closure.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = openTestDatabase();
    await insertTestLocation(db);
  });
  tearDown(() => db.close());

  test('survives a round trip', () async {
    final closure = Closure(
      locationId: 'loc1',
      date: DateTime(2026, 12, 25),
      reason: 'Christmas',
    );

    await db.into(db.closures).insert(closureToCompanion(closure));
    final row = await db.select(db.closures).getSingle();

    expect(closureFromRow(row), closure);
  });
}
