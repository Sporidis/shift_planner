import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/seed.dart';
import 'package:shift_planner/features/employees/presentation/providers/people_providers.dart';
import 'package:shift_planner/features/locations/presentation/providers/location_providers.dart';
import 'package:shift_planner/features/schedule/data/providers.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';
import 'package:shift_planner/features/schedule/presentation/providers/selected_week_provider.dart';
import 'package:shift_planner/features/schedule/presentation/providers/week_providers.dart';

import '../../../../helpers/test_container.dart';
import '../../../../helpers/test_database.dart';

void main() {
  final monday = DateTime(2026, 12, 7);

  test('loads the seeded bakery', () async {
    final (:container, :db) = createTestContainer();
    await seed(db, weekStart: monday);

    expect(
      await container.listenFuture(allPeopleProvider.future),
      hasLength(11),
    );
    expect(
      await container.listenFuture(locationsProvider.future),
      hasLength(4),
    );
    // 3 shops × 6 days + the bakehouse × 6 days.
    expect(
      await container.listenFuture(openingHoursProvider.future),
      hasLength(24),
    );
    expect(await container.listenFuture(closuresProvider.future), hasLength(8));
  });

  test('loads the shifts and absences of the selected week', () async {
    final (:container, :db) = createTestContainer();
    await seed(db, weekStart: monday);
    container.read(selectedWeekProvider.notifier).show(monday);

    expect(
      await container.listenFuture(weekShiftsProvider.future),
      hasLength(34),
    );
    expect(
      await container.listenFuture(weekAbsencesProvider.future),
      hasLength(1),
    );
  });

  group('the shift window', () {
    Shift shiftAt(String id, DateTime start) => Shift(
      id: id,
      personId: 'p1',
      locationId: 'loc1',
      start: start,
      end: start.add(const Duration(hours: 4)),
    );

    test('includes one day on each side of the week', () async {
      final (:container, :db) = createTestContainer();
      await insertTestLocation(db);
      await insertTestPerson(db);
      final repository = container.read(shiftRepositoryProvider);
      for (final shift in [
        shiftAt('too-early', DateTime(2026, 12, 5, 20)), // Saturday before
        shiftAt('sunday', DateTime(2026, 12, 6, 20)),
        shiftAt('next-monday', DateTime(2026, 12, 14, 6)),
        shiftAt('too-late', DateTime(2026, 12, 15, 6)), // Tuesday after
      ]) {
        await repository.save(shift);
      }
      container.read(selectedWeekProvider.notifier).show(monday);

      final shifts = await container.listenFuture(weekShiftsProvider.future);

      expect(shifts.map((s) => s.id), ['sunday', 'next-monday']);
    });

    test('follows the selected week', () async {
      final (:container, :db) = createTestContainer();
      await seed(db, weekStart: monday);
      final week = container.read(selectedWeekProvider.notifier)
        ..show(monday)
        ..next();

      // The next week only sees the seeded week's last day: Sunday 13 Dec,
      // the extra day before it.
      final next = await container.listenFuture(weekShiftsProvider.future);
      expect(next.map((s) => s.start.day), everyElement(13));
      expect(next, hasLength(3));

      week.previous();
      expect(
        await container.listenFuture(weekShiftsProvider.future),
        hasLength(34),
      );
    });
  });
}
