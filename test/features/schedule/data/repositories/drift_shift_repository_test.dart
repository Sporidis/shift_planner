import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/schedule/data/repositories/drift_shift_repository.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

import '../../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late DriftShiftRepository repository;

  setUp(() async {
    db = openTestDatabase();
    repository = DriftShiftRepository(db);
    await insertTestLocation(db);
    await insertTestPerson(db);
  });
  tearDown(() => db.close());

  /// A shift of p1 on [day] Dec 2026 from [from] to [to] (hours).
  Shift shift(String id, {required int day, int from = 8, int to = 16}) {
    return Shift(
      id: id,
      personId: 'p1',
      locationId: 'loc1',
      start: DateTime(2026, 12, day, from),
      end: DateTime(2026, 12, day, to),
    );
  }

  // The week of Mon 7 Dec 2026: [7 Dec 00:00, 14 Dec 00:00).
  final monday = DateTime(2026, 12, 7);
  final nextMonday = DateTime(2026, 12, 14);

  group('watchBetween', () {
    test('returns shifts that start in the range, sorted by start', () async {
      await repository.save(shift('wed', day: 9));
      await repository.save(shift('mon', day: 7));

      final shifts = await repository.watchBetween(monday, nextMonday).first;

      expect(shifts.map((s) => s.id), ['mon', 'wed']);
    });

    test('includes a shift starting exactly at from', () async {
      await repository.save(shift('s1', day: 7, from: 0, to: 6));

      final shifts = await repository.watchBetween(monday, nextMonday).first;

      expect(shifts, hasLength(1));
    });

    test('excludes a shift starting exactly at to', () async {
      await repository.save(shift('s1', day: 14, from: 0, to: 6));

      final shifts = await repository.watchBetween(monday, nextMonday).first;

      expect(shifts, isEmpty);
    });

    test('excludes a shift from the day before', () async {
      await repository.save(shift('s1', day: 6));

      final shifts = await repository.watchBetween(monday, nextMonday).first;

      expect(shifts, isEmpty);
    });

    test('emits again after a save', () async {
      final updates = repository
          .watchBetween(monday, nextMonday)
          .asBroadcastStream();
      expect(await updates.first, isEmpty);
      final nextUpdate = updates.first;

      await repository.save(shift('s1', day: 8));

      expect(await nextUpdate, hasLength(1));
    });
  });

  group('save', () {
    test('updates a shift with an existing id', () async {
      await repository.save(shift('s1', day: 8));

      expect(
        await repository.save(shift('s1', day: 8, to: 18)),
        const Ok(null),
      );

      final shifts = await repository.watchBetween(monday, nextMonday).first;
      expect(shifts.single.end, DateTime(2026, 12, 8, 18));
    });

    test('fails with a Conflict for an unknown person', () async {
      final result = await repository.save(
        shift('s1', day: 8).copyWith(personId: 'nobody'),
      );

      expect((result as Err<void>).failure, isA<Conflict>());
    });

    test('fails with a Conflict when the end is before the start', () async {
      final result = await repository.save(
        shift('s1', day: 8, from: 16, to: 8),
      );

      expect((result as Err<void>).failure, isA<Conflict>());
    });
  });

  group('delete', () {
    test('removes the shift', () async {
      await repository.save(shift('s1', day: 8));

      expect(await repository.delete('s1'), const Ok(null));

      expect(await repository.watchBetween(monday, nextMonday).first, isEmpty);
    });

    test('succeeds for an unknown id', () async {
      expect(await repository.delete('nobody'), const Ok(null));
    });
  });
}
