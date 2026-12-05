import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';

void main() {
  final archivedAt = DateTime(2026, 12);

  Person buildPerson({DateTime? archivedAt}) => Person(
    id: 'p1',
    firstName: 'Anna',
    lastName: 'Peeters',
    jobFunction: JobFunction.baker,
    contractHours: 38,
    homeLocationId: 'loc1',
    archivedAt: archivedAt,
  );

  group('Person', () {
    test('defaults to not a student and active', () {
      final person = buildPerson();

      expect(person.isStudent, isFalse);
      expect(person.archivedAt, isNull);
      expect(person.isActive, isTrue);
    });

    test('fullName joins first and last name', () {
      expect(buildPerson().fullName, 'Anna Peeters');
    });

    test('toString shows id and full name', () {
      expect(buildPerson().toString(), 'Person(p1, Anna Peeters)');
    });
  });

  group('Person archive / restore', () {
    test('archive sets archivedAt and makes the person inactive', () {
      final archived = buildPerson().archive(archivedAt);

      expect(archived.archivedAt, archivedAt);
      expect(archived.isActive, isFalse);
    });

    test('restore clears archivedAt and makes the person active', () {
      final restored = buildPerson(archivedAt: archivedAt).restore();

      expect(restored.archivedAt, isNull);
      expect(restored.isActive, isTrue);
    });

    test('archive keeps all other fields', () {
      final person = buildPerson();
      final archived = person.archive(archivedAt);

      expect(archived.restore(), person);
    });

    test('archive does not change the original', () {
      final person = buildPerson()
      ..archive(archivedAt);

      expect(person.isActive, isTrue);
    });
  });

  group('Person.copyWith', () {
    test('without arguments returns an equal person', () {
      final person = buildPerson();

      expect(person.copyWith(), person);
    });

    test('replaces only the given fields', () {
      final copy = buildPerson().copyWith(
        firstName: 'Bert',
        jobFunction: JobFunction.seller,
        contractHours: 19,
        isStudent: true,
      );

      expect(copy.firstName, 'Bert');
      expect(copy.jobFunction, JobFunction.seller);
      expect(copy.contractHours, 19);
      expect(copy.isStudent, isTrue);
      expect(copy.id, 'p1');
      expect(copy.lastName, 'Peeters');
      expect(copy.homeLocationId, 'loc1');
    });

    test('keeps archivedAt', () {
      final copy = buildPerson(archivedAt: archivedAt)
          .copyWith(firstName: 'Bert');

      expect(copy.archivedAt, archivedAt);
    });
  });

  group('Person equality', () {
    test('people with the same fields are equal and share a hashCode', () {
      final a = buildPerson();
      final b = buildPerson();

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('people with a different field are not equal', () {
      final person = buildPerson();

      expect(person, isNot(person.copyWith(id: 'p2')));
      expect(person, isNot(person.copyWith(firstName: 'Bert')));
      expect(person, isNot(person.copyWith(lastName: 'Janssens')));
      expect(person, isNot(person.copyWith(jobFunction: JobFunction.seller)));
      expect(person, isNot(person.copyWith(contractHours: 19)));
      expect(person, isNot(person.copyWith(homeLocationId: 'loc2')));
      expect(person, isNot(person.copyWith(isStudent: true)));
      expect(person, isNot(person.archive(archivedAt)));
    });
  });
}
