import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/schedule/data/repositories/drift_absence_repository.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';

import '../../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late DriftAbsenceRepository repository;

  setUp(() async {
    db = openTestDatabase();
    repository = DriftAbsenceRepository(db);
    await insertTestLocation(db);
    await insertTestPerson(db);
  });
  tearDown(() => db.close());

  /// An absence of p1 from [from] to [to] (both dates in Dec 2026).
  Absence absence(String id, {required int from, required int to}) {
    return Absence(
      id: id,
      personId: 'p1',
      start: DateTime(2026, 12, from),
      end: DateTime(2026, 12, to),
      type: AbsenceType.leave,
    );
  }

  // The week of Mon 7 Dec 2026: [7 Dec 00:00, 14 Dec 00:00).
  final monday = DateTime(2026, 12, 7);
  final nextMonday = DateTime(2026, 12, 14);

  Future<List<Absence>> week() =>
      repository.watchBetween(monday, nextMonday).first;

  group('watchBetween', () {
    test('includes an absence that started before the week', () async {
      // Saturday to Wednesday: overlaps the week, though it started before.
      await repository.save(absence('a1', from: 5, to: 10));

      expect(await week(), hasLength(1));
    });

    test('includes an absence inside the week, sorted by start', () async {
      await repository.save(absence('late', from: 11, to: 12));
      await repository.save(absence('early', from: 8, to: 9));

      expect((await week()).map((a) => a.id), ['early', 'late']);
    });

    test('excludes an absence that ends exactly at from', () async {
      await repository.save(absence('a1', from: 5, to: 7));

      expect(await week(), isEmpty);
    });

    test('excludes an absence that starts exactly at to', () async {
      await repository.save(absence('a1', from: 14, to: 16));

      expect(await week(), isEmpty);
    });
  });

  group('save', () {
    test('updates an absence with an existing id', () async {
      await repository.save(absence('a1', from: 8, to: 9));

      expect(
        await repository.save(absence('a1', from: 8, to: 11)),
        const Ok(null),
      );

      expect((await week()).single.end, DateTime(2026, 12, 11));
    });

    test('fails with a Conflict for an unknown person', () async {
      final result = await repository.save(
        absence('a1', from: 8, to: 9).copyWith(personId: 'nobody'),
      );

      expect((result as Err<void>).failure, isA<Conflict>());
    });
  });

  group('delete', () {
    test('removes the absence', () async {
      await repository.save(absence('a1', from: 8, to: 9));

      expect(await repository.delete('a1'), const Ok(null));

      expect(await week(), isEmpty);
    });

    test('succeeds for an unknown id', () async {
      expect(await repository.delete('nobody'), const Ok(null));
    });
  });
}
