import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/employees/data/providers.dart';
import 'package:shift_planner/features/employees/data/repositories/drift_person_repository.dart';

import '../../../helpers/test_container.dart';
import '../../../helpers/test_database.dart';

void main() {
  test('personRepositoryProvider uses drift on the app database', () async {
    final (:container, :db) = createTestContainer();
    await insertTestLocation(db);
    await insertTestPerson(db);

    final repository = container.read(personRepositoryProvider);

    expect(repository, isA<DriftPersonRepository>());
    // Sees the person inserted directly: proves it uses the same database.
    expect(await repository.watchAll().first, hasLength(1));
  });
}
