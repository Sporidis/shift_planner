import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/database_provider.dart';

import '../../helpers/test_container.dart';

void main() {
  test('can be replaced by an in-memory database in tests', () {
    final (:container, :db) = createTestContainer();

    expect(container.read(appDatabaseProvider), same(db));
  });
}
