import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/seed.dart';
import 'package:shift_planner/features/schedule/presentation/providers/schedule_context_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/selected_week_provider.dart';

import '../../../../helpers/test_container.dart';

void main() {
  test('combines everything for the selected week', () async {
    final monday = DateTime(2026, 12, 7);
    final (:container, :db) = createTestContainer();
    await seed(db, weekStart: monday);
    container.read(selectedWeekProvider.notifier).show(monday);

    final context = await container.listenFuture(
      scheduleContextProvider.future,
    );

    expect(context.weekStart, monday);
    expect(context.people, hasLength(11));
    expect(context.people['lien']?.isStudent, isTrue);
    expect(context.locations[SeedIds.gent]?.personInChargeId, 'tom');
    expect(context.openingHours, hasLength(24));
    expect(context.closures, hasLength(8));
    expect(context.shifts, hasLength(34));
    expect(context.absences, hasLength(1));
  });
}
