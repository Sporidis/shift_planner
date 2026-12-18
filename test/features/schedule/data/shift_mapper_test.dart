import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/features/schedule/data/mappers/shift_mapper.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = openTestDatabase();
    await insertTestLocation(db);
    await insertTestPerson(db);
  });
  tearDown(() => db.close());

  test('survives a round trip', () async {
    final shift = Shift(
      id: 's1',
      personId: 'p1',
      locationId: 'loc1',
      start: DateTime(2026, 12, 7, 7),
      end: DateTime(2026, 12, 7, 15, 30),
    );

    await db.into(db.shifts).insert(shiftToCompanion(shift));
    final row = await db.select(db.shifts).getSingle();

    expect(shiftFromRow(row), shift);
  });

  test('keeps a night shift that crosses midnight', () async {
    final night = Shift(
      id: 's1',
      personId: 'p1',
      locationId: 'loc1',
      start: DateTime(2026, 12, 7, 22),
      end: DateTime(2026, 12, 8, 6),
    );

    await db.into(db.shifts).insert(shiftToCompanion(night));
    final row = await db.select(db.shifts).getSingle();

    expect(shiftFromRow(row), night);
  });
}
