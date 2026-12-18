import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/employees/data/repositories/drift_person_repository.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';

import '../../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late DriftPersonRepository repository;

  setUp(() async {
    db = openTestDatabase();
    repository = DriftPersonRepository(db);
    await insertTestLocation(db);
  });
  tearDown(() => db.close());

  Person person(String id, String firstName, String lastName) => Person(
    id: id,
    firstName: firstName,
    lastName: lastName,
    jobFunction: JobFunction.seller,
    contractHours: 16,
    homeLocationId: 'loc1',
  );

  final lien = person('p1', 'Lien', 'Maes');
  final at = DateTime(2026, 12, 18, 9);

  group('save', () {
    test('stores a new person', () async {
      expect(await repository.save(lien), const Ok(null));
      expect(await repository.watchAll().first, [lien]);
    });

    test('updates a person with an existing id', () async {
      await repository.save(lien);

      await repository.save(lien.copyWith(contractHours: 24));

      final people = await repository.watchAll().first;
      expect(people.single.contractHours, 24);
    });

    test('fails with a Conflict for an unknown home location', () async {
      final result = await repository.save(
        lien.copyWith(homeLocationId: 'nowhere'),
      );

      expect((result as Err<void>).failure, isA<Conflict>());
    });
  });

  group('watchAll', () {
    test('sorts by first name, then last name', () async {
      await repository.save(person('p1', 'Tom', 'Claes'));
      await repository.save(person('p2', 'Lien', 'Maes'));
      await repository.save(person('p3', 'Lien', 'Aerts'));

      final people = await repository.watchAll().first;

      expect(people.map((p) => p.fullName), [
        'Lien Aerts',
        'Lien Maes',
        'Tom Claes',
      ]);
    });

    test('includes archived people', () async {
      await repository.save(lien);
      await repository.archive('p1', at);

      expect(await repository.watchAll().first, hasLength(1));
    });

    test('emits again after a save', () async {
      final updates = repository.watchAll().asBroadcastStream();
      expect(await updates.first, isEmpty);
      final nextUpdate = updates.first;

      await repository.save(lien);

      expect(await nextUpdate, [lien]);
    });
  });

  group('archive and restore', () {
    test('watchActive leaves out an archived person', () async {
      await repository.save(lien);
      await repository.save(person('p2', 'Tom', 'Claes'));

      expect(await repository.archive('p1', at), const Ok(null));

      final active = await repository.watchActive().first;
      expect(active.map((p) => p.id), ['p2']);
    });

    test('archive stores the given moment', () async {
      await repository.save(lien);

      await repository.archive('p1', at);

      final people = await repository.watchAll().first;
      expect(people.single.archivedAt, at);
    });

    test('archive keeps all other fields', () async {
      await repository.save(lien);

      await repository.archive('p1', at);

      final people = await repository.watchAll().first;
      expect(people.single, lien.archive(at));
    });

    test('restore makes the person active again', () async {
      await repository.save(lien);
      await repository.archive('p1', at);

      expect(await repository.restore('p1'), const Ok(null));

      expect(await repository.watchActive().first, [lien]);
    });

    test('archive fails with NotFound for an unknown id', () async {
      expect(
        await repository.archive('nobody', at),
        const Err<void>(NotFound()),
      );
    });

    test('restore fails with NotFound for an unknown id', () async {
      expect(
        await repository.restore('nobody'),
        const Err<void>(NotFound()),
      );
    });
  });
}
