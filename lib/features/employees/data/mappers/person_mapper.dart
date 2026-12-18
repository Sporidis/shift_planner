import 'package:drift/drift.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';

/// A database row as a domain [Person].
///
/// Throws an [ArgumentError] when the stored job function is unknown.
Person personFromRow(PersonRow row) => Person(
  id: row.id,
  firstName: row.firstName,
  lastName: row.lastName,
  jobFunction: JobFunction.values.byName(row.jobFunction),
  contractHours: row.contractHours,
  homeLocationId: row.homeLocationId,
  isStudent: row.isStudent,
  archivedAt: row.archivedAt,
);

/// A [Person] as the values to insert or update in the database.
PeopleCompanion personToCompanion(Person person) => PeopleCompanion.insert(
  id: person.id,
  firstName: person.firstName,
  lastName: person.lastName,
  jobFunction: person.jobFunction.name,
  contractHours: person.contractHours,
  homeLocationId: person.homeLocationId,
  isStudent: Value(person.isStudent),
  archivedAt: Value(person.archivedAt),
);
