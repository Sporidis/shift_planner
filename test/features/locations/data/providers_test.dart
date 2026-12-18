import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/features/locations/data/providers.dart';
import 'package:shift_planner/features/locations/data/repositories/drift_location_repository.dart';

import '../../../helpers/test_container.dart';
import '../../../helpers/test_database.dart';

void main() {
  test('locationRepositoryProvider uses drift on the app database', () async {
    final (:container, :db) = createTestContainer();
    await insertTestLocation(db);

    final repository = container.read(locationRepositoryProvider);

    expect(repository, isA<DriftLocationRepository>());
    expect(await repository.watchAll().first, hasLength(1));
  });
}
