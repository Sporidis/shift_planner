import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/features/schedule/data/mappers/absence_mapper.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = openTestDatabase();
    await insertTestLocation(db);
    await insertTestPerson(db);
  });
  tearDown(() => db.close());

  Future<Absence> roundTrip(Absence absence) async {
    await db
        .into(db.absences)
        .insertOnConflictUpdate(absenceToCompanion(absence));
    final row = await db.select(db.absences).getSingle();
    return absenceFromRow(row);
  }

  final flu = Absence(
    id: 'a1',
    personId: 'p1',
    start: DateTime(2026, 12, 7),
    end: DateTime(2026, 12, 9),
    type: AbsenceType.sick,
    reason: 'Flu',
  );

  test('survives a round trip, type and reason included', () async {
    expect(await roundTrip(flu), flu);
  });

  test('keeps a missing reason as null', () async {
    final result = await roundTrip(flu.withoutReason());

    expect(result.reason, isNull);
  });

  test('saving after withoutReason clears the stored reason', () async {
    await roundTrip(flu);

    final result = await roundTrip(flu.withoutReason());

    expect(result.reason, isNull);
  });

  test('an unknown type throws', () {
    final row = AbsenceRow(
      id: 'a1',
      personId: 'p1',
      start: DateTime(2026, 12, 7),
      end: DateTime(2026, 12, 9),
      type: 'holiday',
    );

    expect(() => absenceFromRow(row), throwsArgumentError);
  });
}
