import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/employees/data/mappers/person_mapper.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/locations/data/mappers/closure_mapper.dart';
import 'package:shift_planner/features/locations/data/mappers/location_mapper.dart';
import 'package:shift_planner/features/locations/data/mappers/opening_hours_mapper.dart';
import 'package:shift_planner/features/locations/data/repositories/drift_location_repository.dart';
import 'package:shift_planner/features/locations/domain/entities/closure.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/domain/entities/opening_hours.dart';

import '../../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late DriftLocationRepository repository;

  setUp(() {
    db = openTestDatabase();
    repository = DriftLocationRepository(db);
  });
  tearDown(() => db.close());

  Location location(String id, String name) => Location(
    id: id,
    name: name,
    type: LocationType.shop,
    color: LocationColor.blue,
  );

  Future<void> insertLocations(List<Location> locations) async {
    for (final l in locations) {
      await db.into(db.locations).insert(locationToCompanion(l));
    }
  }

  OpeningHours hours(String locationId, int weekday) => OpeningHours(
    locationId: locationId,
    weekday: weekday,
    opensAt: const Duration(hours: 7),
    closesAt: const Duration(hours: 18),
  );

  test('watchAll returns locations sorted by name', () async {
    await insertLocations([location('b', 'Zottegem'), location('a', 'Brugge')]);

    final locations = await repository.watchAll().first;

    expect(locations.map((l) => l.name), ['Brugge', 'Zottegem']);
  });

  test('watchAll emits again after a change', () async {
    final updates = repository.watchAll().asBroadcastStream();
    expect(await updates.first, isEmpty);
    final nextUpdate = updates.first;

    await insertLocations([location('a', 'Brugge')]);

    expect(await nextUpdate, hasLength(1));
  });

  test('watchOpeningHours sorts by location, then weekday', () async {
    await insertLocations([location('a', 'A'), location('b', 'B')]);
    for (final h in [
      hours('b', DateTime.monday),
      hours('a', DateTime.wednesday),
      hours('a', DateTime.tuesday),
    ]) {
      await db.into(db.openingHoursTable).insert(openingHoursToCompanion(h));
    }

    final result = await repository.watchOpeningHours().first;

    expect(result, [
      hours('a', DateTime.tuesday),
      hours('a', DateTime.wednesday),
      hours('b', DateTime.monday),
    ]);
  });

  test('watchClosures sorts by location, then date', () async {
    await insertLocations([location('a', 'A'), location('b', 'B')]);
    final closures = [
      Closure(locationId: 'b', date: DateTime(2026, 12, 25), reason: 'X'),
      Closure(locationId: 'a', date: DateTime(2027), reason: 'New Year'),
      Closure(locationId: 'a', date: DateTime(2026, 12, 25), reason: 'X'),
    ];
    for (final c in closures) {
      await db.into(db.closures).insert(closureToCompanion(c));
    }

    final result = await repository.watchClosures().first;

    expect(result, [closures[2], closures[1], closures[0]]);
  });

  group('setLead', () {
    const tom = Person(
      id: 'tom',
      firstName: 'Tom',
      lastName: 'Peeters',
      jobFunction: JobFunction.seller,
      contractHours: 38,
      homeLocationId: 'a',
    );

    Future<String?> leadOf(String locationId) async {
      final locations = await repository.watchAll().first;
      return locations
          .firstWhere((location) => location.id == locationId)
          .personInChargeId;
    }

    setUp(() async {
      await insertLocations([location('a', 'Brugge')]);
      await db.into(db.people).insert(personToCompanion(tom));
    });

    test('makes a person the lead', () async {
      final result = await repository.setLead('a', 'tom');

      expect(result, isA<Ok<void>>());
      expect(await leadOf('a'), 'tom');
    });

    test('leaves a location without a lead', () async {
      await repository.setLead('a', 'tom');

      await repository.setLead('a', null);

      expect(await leadOf('a'), isNull);
    });

    test('fails for a location that does not exist', () async {
      expect(
        await repository.setLead('nowhere', 'tom'),
        const Err<void>(NotFound()),
      );
    });

    test('fails for a person who does not exist', () async {
      expect(await repository.setLead('a', 'nobody'), isA<Err<void>>());
      expect(await leadOf('a'), isNull);
    });
  });
}
