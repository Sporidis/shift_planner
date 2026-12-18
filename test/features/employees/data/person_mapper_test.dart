import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/features/employees/data/mappers/person_mapper.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = openTestDatabase();
    await insertTestLocation(db);
  });
  tearDown(() => db.close());

  Future<Person> roundTrip(Person person) async {
    await db.into(db.people).insert(personToCompanion(person));
    final row = await db.select(db.people).getSingle();
    return personFromRow(row);
  }

  const lien = Person(
    id: 'p1',
    firstName: 'Lien',
    lastName: 'Maes',
    jobFunction: JobFunction.seller,
    contractHours: 16.5,
    homeLocationId: 'loc1',
  );

  test('survives a round trip, home location included', () async {
    expect(await roundTrip(lien), lien);
  });

  test('keeps student and archived', () async {
    final archivedStudent = lien
        .copyWith(isStudent: true)
        .archive(DateTime(2026, 12, 1, 9, 30));

    expect(await roundTrip(archivedStudent), archivedStudent);
  });

  test('an unknown job function throws', () {
    const row = PersonRow(
      id: 'p1',
      firstName: 'Lien',
      lastName: 'Maes',
      jobFunction: 'driver',
      contractHours: 16,
      homeLocationId: 'loc1',
      isStudent: false,
    );

    expect(() => personFromRow(row), throwsArgumentError);
  });
}
