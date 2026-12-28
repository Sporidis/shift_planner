import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/domain/use_cases/save_employee.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';

import '../../../../helpers/recording_location_repository.dart';
import '../../../../helpers/recording_person_repository.dart';

/// Sofie, a seller at home in [homeLocationId].
Person _sofie({String id = 'draft', String homeLocationId = 'gent'}) => Person(
  id: id,
  firstName: 'Sofie',
  lastName: 'Peeters',
  jobFunction: JobFunction.seller,
  contractHours: 24,
  homeLocationId: homeLocationId,
);

/// Gent and Melle, two shops, with [gentLead] and [melleLead]; and the
/// bakehouse, led by nobody.
List<Location> _locations({String? gentLead, String? melleLead}) => [
  Location(
    id: 'gent',
    name: 'Gent',
    type: LocationType.shop,
    color: LocationColor.blue,
    personInChargeId: gentLead,
  ),
  Location(
    id: 'melle',
    name: 'Melle',
    type: LocationType.shop,
    color: LocationColor.green,
    personInChargeId: melleLead,
  ),
  const Location(
    id: 'bakehouse',
    name: 'Bakehouse',
    type: LocationType.bakehouse,
    color: LocationColor.amber,
  ),
];

void main() {
  late RecordingPersonRepository people;
  late RecordingLocationRepository locations;
  late SaveEmployee saveEmployee;

  // A fixed id instead of a random uuid, so the tests can check it.
  setUp(() {
    people = RecordingPersonRepository();
    locations = RecordingLocationRepository();
    saveEmployee = SaveEmployee(
      people: people,
      locations: locations,
      newId: () => 'new-id',
    );
  });

  Future<Result<Person>> save(
    Person person, {
    bool isNew = false,
    bool makeLead = false,
    List<Location>? withLocations,
  }) => saveEmployee(
    SaveEmployeeInput(
      person,
      isNew: isNew,
      makeLead: makeLead,
      locations: withLocations ?? _locations(),
    ),
  );

  group('saves', () {
    test('a new employee under a real id', () async {
      final result = await save(_sofie(), isNew: true);

      expect(people.saved.single.id, 'new-id');
      expect(result, Ok(_sofie(id: 'new-id')));
    });

    test('an existing employee under their own id', () async {
      saveEmployee = SaveEmployee(
        people: people,
        locations: locations,
        newId: () => fail('an existing employee needs no new id'),
      );

      await save(_sofie(id: 'sofie'));

      expect(people.saved.single.id, 'sofie');
    });
  });

  group('the lead', () {
    test('of their home shop, replacing who led it before', () async {
      await save(
        _sofie(id: 'sofie'),
        makeLead: true,
        withLocations: _locations(gentLead: 'tom'),
      );

      expect(locations.leadChanges, [(locationId: 'gent', personId: 'sofie')]);
    });

    test('of a new employee, under their real id', () async {
      await save(_sofie(), isNew: true, makeLead: true);

      expect(locations.leadChanges, [(locationId: 'gent', personId: 'new-id')]);
    });

    test('is not changed when it already is them', () async {
      await save(
        _sofie(id: 'sofie'),
        makeLead: true,
        withLocations: _locations(gentLead: 'sofie'),
      );

      expect(locations.leadChanges, isEmpty);
    });

    test('is given up when they are no longer to lead', () async {
      await save(
        _sofie(id: 'sofie'),
        withLocations: _locations(gentLead: 'sofie'),
      );

      expect(locations.leadChanges, [(locationId: 'gent', personId: null)]);
    });

    test('moves with them to a new home shop', () async {
      await save(
        _sofie(id: 'sofie', homeLocationId: 'melle'),
        makeLead: true,
        withLocations: _locations(gentLead: 'sofie'),
      );

      expect(locations.leadChanges, [
        (locationId: 'gent', personId: null),
        (locationId: 'melle', personId: 'sofie'),
      ]);
    });

    test('is never a student', () async {
      await save(_sofie(id: 'sofie').copyWith(isStudent: true), makeLead: true);

      expect(locations.leadChanges, isEmpty);
    });

    test('is given up when a lead becomes a student', () async {
      await save(
        _sofie(id: 'sofie').copyWith(isStudent: true),
        makeLead: true,
        withLocations: _locations(gentLead: 'sofie'),
      );

      expect(locations.leadChanges, [(locationId: 'gent', personId: null)]);
    });

    test('of the bakehouse too', () async {
      await save(
        _sofie(id: 'sofie', homeLocationId: 'bakehouse'),
        makeLead: true,
      );

      expect(locations.leadChanges, [
        (locationId: 'bakehouse', personId: 'sofie'),
      ]);
    });
  });

  group('fails', () {
    test('when the person cannot be saved, and changes no lead', () async {
      people = RecordingPersonRepository(
        saveResult: const Err(Conflict('home does not exist')),
      );
      saveEmployee = SaveEmployee(
        people: people,
        locations: locations,
        newId: () => 'new-id',
      );

      final result = await save(_sofie(id: 'sofie'), makeLead: true);

      expect(result, const Err<Person>(Conflict('home does not exist')));
      expect(locations.leadChanges, isEmpty);
    });

    test('when the lead cannot be set', () async {
      locations = RecordingLocationRepository(
        setLeadResult: const Err(NotFound()),
      );
      saveEmployee = SaveEmployee(
        people: people,
        locations: locations,
        newId: () => 'new-id',
      );

      final result = await save(_sofie(id: 'sofie'), makeLead: true);

      expect(result, const Err<Person>(NotFound()));
    });
  });
}
