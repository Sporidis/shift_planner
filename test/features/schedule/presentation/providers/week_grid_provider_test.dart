import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/seed.dart';
import 'package:shift_planner/features/schedule/presentation/providers/selected_week_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_grid_provider.dart';

import '../../../../helpers/test_container.dart';

void main() {
  test('lays out the selected week from the database', () async {
    final monday = DateTime(2026, 12, 7);
    final (:container, :db) = createTestContainer();
    await seed(db, weekStart: monday);
    container.read(selectedWeekProvider.notifier).show(monday);

    final grid = await container.listenFuture(weekGridProvider.future);

    expect(grid.weekStart, monday);
    expect(grid.isEmpty, isFalse);
    expect(grid.groups.map((group) => group.location.name), [
      'Destelbergen',
      'Gent',
      'Melle',
      'Bakehouse',
    ]);
  });
}
