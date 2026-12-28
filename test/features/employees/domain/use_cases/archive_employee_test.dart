import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/domain/use_cases/archive_employee.dart';
import 'package:shift_planner/features/employees/domain/use_cases/restore_employee.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';

import '../../../../helpers/recording_location_repository.dart';
import '../../../../helpers/recording_person_repository.dart';

const _tom = Person(
  id: 'tom',
  firstName: 'Tom',
  lastName: 'Claes',
  jobFunction: JobFunction.seller,
  contractHours: 38,
  homeLocationId: 'gent',
);

/// Gent, led by [gentLead].
List<Location> _locations({String? gentLead}) => [
  Location(
    id: 'gent',
    name: 'Gent',
    type: LocationType.shop,
    color: LocationColor.blue,
    personInChargeId: gentLead,
  ),
];

final _now = DateTime(2026, 12, 28, 19, 40);

void main() {
  late RecordingPersonRepository people;
  late RecordingLocationRepository locations;

  setUp(() {
    people = RecordingPersonRepository();
    locations = RecordingLocationRepository();
  });

  ArchiveEmployee archiveEmployee() =>
      ArchiveEmployee(people: people, locations: locations, now: () => _now);

  RestoreEmployee restoreEmployee() =>
      RestoreEmployee(people: people, locations: locations);

  group('archiving', () {
    test('archives the person now', () async {
      final result = await archiveEmployee()(
        ArchiveEmployeeInput(_tom, locations: _locations()),
      );

      expect(people.archived, [(id: 'tom', at: _now)]);
      expect(switch (result) {
        Ok(:final value) => value.person.archivedAt,
        Err() => null,
      }, _now);
    });

    test('leaves what they led without a lead, and remembers it', () async {
      final result = await archiveEmployee()(
        ArchiveEmployeeInput(_tom, locations: _locations(gentLead: 'tom')),
      );

      expect(locations.leadChanges, [(locationId: 'gent', personId: null)]);
      expect(
        switch (result) {
          Ok(:final value) => value.ledLocationIds,
          Err() => null,
        },
        ['gent'],
      );
    });

    test('changes no lead when they led nothing', () async {
      await archiveEmployee()(
        ArchiveEmployeeInput(_tom, locations: _locations(gentLead: 'an')),
      );

      expect(locations.leadChanges, isEmpty);
    });

    test('stops when the person cannot be archived', () async {
      people = RecordingPersonRepository(archiveResult: const Err(NotFound()));

      final result = await archiveEmployee()(
        ArchiveEmployeeInput(_tom, locations: _locations(gentLead: 'tom')),
      );

      expect(result, const Err<ArchivedEmployee>(NotFound()));
      expect(locations.leadChanges, isEmpty);
    });
  });

  group('restoring', () {
    final archivedTom = ArchivedEmployee(
      _tom.archive(_now),
      ledLocationIds: const ['gent'],
    );

    test('makes the person active again', () async {
      final result = await restoreEmployee()(
        RestoreEmployeeInput(archivedTom, locations: _locations()),
      );

      expect(people.restored, ['tom']);
      expect(result, const Ok(_tom));
    });

    test('gives back the lead of what they led', () async {
      await restoreEmployee()(
        RestoreEmployeeInput(archivedTom, locations: _locations()),
      );

      expect(locations.leadChanges, [(locationId: 'gent', personId: 'tom')]);
    });

    test('leaves the lead to whoever took over meanwhile', () async {
      await restoreEmployee()(
        RestoreEmployeeInput(
          archivedTom,
          locations: _locations(gentLead: 'an'),
        ),
      );

      expect(locations.leadChanges, isEmpty);
    });

    test('stops when the person cannot be restored', () async {
      people = RecordingPersonRepository(restoreResult: const Err(NotFound()));

      final result = await restoreEmployee()(
        RestoreEmployeeInput(archivedTom, locations: _locations()),
      );

      expect(result, const Err<Person>(NotFound()));
      expect(locations.leadChanges, isEmpty);
    });
  });
}
