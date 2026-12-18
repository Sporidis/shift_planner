import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/core/database/guard_write.dart';
import 'package:shift_planner/core/result.dart';

import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  test('returns Ok when the write succeeds', () async {
    expect(await guardWrite(() => insertTestLocation(db)), const Ok(null));
  });

  test('turns a missing foreign key into a Conflict', () async {
    // No location 'loc1' exists, so the person cannot point to it.
    final result = await guardWrite(() => insertTestPerson(db));

    expect(result, isA<Err<void>>());
    expect((result as Err<void>).failure, isA<Conflict>());
  });

  test('turns a broken CHECK constraint into a Conflict', () async {
    await insertTestLocation(db);
    await insertTestPerson(db);

    final result = await guardWrite(
      () => db
          .into(db.shifts)
          .insert(
            ShiftsCompanion.insert(
              id: 's1',
              personId: 'p1',
              locationId: 'loc1',
              start: DateTime(2026, 12, 7, 16),
              end: DateTime(2026, 12, 7, 8),
            ),
          ),
    );

    expect((result as Err<void>).failure, isA<Conflict>());
  });

  test('turns any other exception into Unexpected', () async {
    final error = Exception('disk full');

    final result = await guardWrite(() async => throw error);

    expect(result, Err<void>(Unexpected(error)));
  });

  test('does not hide errors from bugs', () async {
    await expectLater(
      guardWrite(() async => throw StateError('bug')),
      throwsStateError,
    );
  });
}
