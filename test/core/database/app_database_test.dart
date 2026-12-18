import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/app_database.dart';

void main() {
  group('AppDatabase()', () {
    late AppDatabase db;

    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    Future<void> insertLocation() {
      return db
          .into(db.locations)
          .insert(
            LocationsCompanion.insert(
              id: 'loc1',
              name: 'Shop 1',
              type: 'shop',
              colorKey: 'blue',
            ),
          );
    }

    test('can insert a location and a person and read them back', () async {
      await insertLocation();
      await db
          .into(db.people)
          .insert(
            PeopleCompanion.insert(
              id: 'p1',
              firstName: 'John',
              lastName: 'Doe',
              jobFunction: 'baker',
              contractHours: 38,
              homeLocationId: 'loc1',
            ),
          );

      final person = await db.select(db.people).getSingle();

      expect(person.id, 'p1');
      expect(person.firstName, 'John');
      expect(person.homeLocationId, 'loc1');
      expect(person.isStudent, isFalse); // the default from the table
    });

    test('rejects a person whose home location does not exist', () async {
      expect(
        () => db
            .into(db.people)
            .insert(
              PeopleCompanion.insert(
                id: 'p1',
                firstName: 'John',
                lastName: 'Doe',
                jobFunction: 'baker',
                contractHours: 38,
                homeLocationId: 'does-not-exist',
              ),
            ),
        throwsA(isA<Exception>()),
      );
    });

    test('the default constructor leaves a new database empty', () async {
      expect(await db.select(db.people).get(), isEmpty);
    });
  });

  // Its own group, without the setUp above: drift warns when two
  // databases are open at the same time.
  group('AppDatabase.demo()', () {
    test('demo fills a new database with the bakery', () async {
      final demo = AppDatabase.demo(NativeDatabase.memory());
      addTearDown(demo.close);

      expect(await demo.select(demo.people).get(), hasLength(11));
      expect(await demo.select(demo.locations).get(), hasLength(4));
    });
  });
}
