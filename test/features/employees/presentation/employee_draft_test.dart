import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/theme/location_color.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/presentation/employee_draft.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';

/// A filled-in, valid form: Sofie, a seller in Gent, 24 hours.
const _sofie = EmployeeDraft(
  homeLocationId: 'gent',
  firstName: 'Sofie',
  lastName: 'Peeters',
  jobFunction: JobFunction.seller,
  contractHoursText: '24',
);

const _tom = Person(
  id: 'tom',
  firstName: 'Tom',
  lastName: 'Claes',
  jobFunction: JobFunction.seller,
  contractHours: 38,
  homeLocationId: 'gent',
);

/// Gent led by [gentLead], and the bakehouse, led by nobody.
Map<String, Location> _locations({String? gentLead}) => {
  'gent': Location(
    id: 'gent',
    name: 'Gent',
    type: LocationType.shop,
    color: LocationColor.blue,
    personInChargeId: gentLead,
  ),
  'bakehouse': const Location(
    id: 'bakehouse',
    name: 'Bakehouse',
    type: LocationType.bakehouse,
    color: LocationColor.amber,
  ),
};

void main() {
  group('a new employee', () {
    const blank = EmployeeDraft(homeLocationId: 'gent');

    test('starts empty, with no job chosen', () {
      expect(blank.isNew, isTrue);
      expect(blank.jobFunction, isNull);
      expect(blank.canSave, isFalse);
    });

    test('needs a first name, a last name, a job and contract hours', () {
      expect(blank.firstNameError, 'Enter a first name.');
      expect(blank.lastNameError, 'Enter a last name.');
      expect(blank.jobError, 'Choose baker or sales.');
      expect(blank.contractHoursError, 'Enter the contract hours.');
    });

    test('does not count spaces as a name', () {
      expect(blank.copyWith(firstName: '  ').firstNameError, isNotNull);
    });

    test('can be saved once everything is filled in', () {
      expect(_sofie.canSave, isTrue);
      expect(_sofie.toPerson()?.id, EmployeeDraft.draftId);
    });

    test('gives nothing to save while something is missing', () {
      expect(blank.toPerson(), isNull);
    });
  });

  group('contract hours', () {
    String? errorFor(String typed) =>
        _sofie.copyWith(contractHoursText: typed).contractHoursError;

    test('are between 1 and 40', () {
      expect(errorFor('1'), isNull);
      expect(errorFor('40'), isNull);
      expect(errorFor('0'), 'Contract hours are between 1 and 40.');
      expect(errorFor('41'), 'Contract hours are between 1 and 40.');
    });

    test('take a decimal comma as well as a dot', () {
      expect(_sofie.copyWith(contractHoursText: '24,5').contractHours, 24.5);
      expect(_sofie.copyWith(contractHoursText: '24.5').contractHours, 24.5);
    });

    test('must be a number', () {
      expect(errorFor('twenty'), 'Enter the contract hours.');
    });
  });

  group('an existing employee', () {
    final draft = EmployeeDraft.of(_tom, isLead: true);

    test('starts with their details', () {
      expect(draft.isNew, isFalse);
      expect(draft.firstName, 'Tom');
      expect(draft.jobFunction, JobFunction.seller);
      expect(draft.contractHoursText, '38');
      expect(draft.isLead, isTrue);
    });

    test('comes back as the same person when nothing changed', () {
      expect(draft.toPerson(), _tom);
    });

    test('stays archived when an archived person is edited', () {
      final archivedTom = _tom.archive(DateTime(2026, 12));

      expect(
        EmployeeDraft.of(archivedTom, isLead: false).toPerson(),
        archivedTom,
      );
    });

    test('drops the spaces around the names', () {
      final person = draft.copyWith(firstName: ' Tom ').toPerson();

      expect(person?.firstName, 'Tom');
    });
  });

  group('the lead', () {
    test('is possible in a shop and in the bakehouse', () {
      expect(_sofie.canLead(_locations()), isTrue);
      expect(
        _sofie.copyWith(homeLocationId: 'bakehouse').canLead(_locations()),
        isTrue,
      );
    });

    test('is not possible for a student', () {
      expect(_sofie.copyWith(isStudent: true).canLead(_locations()), isFalse);
    });

    test('is unticked when they become a student', () {
      final draft = _sofie.copyWith(isLead: true).asStudent(isStudent: true);

      expect(draft.isStudent, isTrue);
      expect(draft.isLead, isFalse);
    });

    test('stays as it was when they stop being a student', () {
      final draft = _sofie.copyWith(isLead: true).asStudent(isStudent: false);

      expect(draft.isLead, isTrue);
    });

    test('is unticked when they move to a location that is not known', () {
      final draft = _sofie
          .copyWith(isLead: true)
          .movedTo('nowhere', _locations());

      expect(draft.homeLocationId, 'nowhere');
      expect(draft.isLead, isFalse);
    });

    test('stays ticked when they move to the bakehouse', () {
      final draft = _sofie
          .copyWith(isLead: true)
          .movedTo('bakehouse', _locations());

      expect(draft.isLead, isTrue);
    });

    test('stays ticked when they move to another shop', () {
      final locations = {
        ..._locations(),
        'melle': const Location(
          id: 'melle',
          name: 'Melle',
          type: LocationType.shop,
          color: LocationColor.green,
        ),
      };

      final draft = _sofie.copyWith(isLead: true).movedTo('melle', locations);

      expect(draft.isLead, isTrue);
    });

    test('says who gets replaced', () {
      final notices = _sofie.copyWith(isLead: true).leadNotices(
        _locations(gentLead: 'tom'),
        {'tom': _tom},
      );

      expect(notices, [
        'Tom is lead of Gent now. Saving makes Sofie the lead instead.',
      ]);
    });

    test('says nothing when the shop has no lead yet', () {
      final notices = _sofie.copyWith(isLead: true).leadNotices(_locations(), {
        'tom': _tom,
      });

      expect(notices, isEmpty);
    });

    test('says nothing when they already are the lead', () {
      final notices = EmployeeDraft.of(
        _tom,
        isLead: true,
      ).leadNotices(_locations(gentLead: 'tom'), {'tom': _tom});

      expect(notices, isEmpty);
    });

    test('says the shop is left without a lead when they step down', () {
      final notices = EmployeeDraft.of(
        _tom,
        isLead: false,
      ).leadNotices(_locations(gentLead: 'tom'), {'tom': _tom});

      expect(notices, ['Gent will have no lead.']);
    });

    test('says the old shop is left without a lead when they move', () {
      final notices = EmployeeDraft.of(_tom, isLead: true)
          .copyWith(homeLocationId: 'bakehouse')
          .leadNotices(_locations(gentLead: 'tom'), {'tom': _tom});

      expect(notices, ['Gent will have no lead.']);
    });

    test('names "this person" while no first name is typed', () {
      final notices = _sofie.copyWith(firstName: '', isLead: true).leadNotices(
        _locations(gentLead: 'tom'),
        {'tom': _tom},
      );

      expect(
        notices.single,
        endsWith('Saving makes this person the lead instead.'),
      );
    });
  });
}
