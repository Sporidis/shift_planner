import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'package:shift_planner/core/database/seed.dart';
import 'package:shift_planner/core/database/tables.dart';
import 'package:shift_planner/core/utils/dates.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Locations, People, OpeningHoursTable, Closures, Shifts, Absences],
)
class AppDatabase extends _$AppDatabase {
  /// An empty database. Pass an executor in tests
  /// (`NativeDatabase.memory()`).
  new([QueryExecutor? executor])
    : _seedDemoData = false,
      super(executor ?? _open());

  /// Like the default, but filled with the demo bakery the first time the
  /// database is created.
  new demo([QueryExecutor? executor])
    : _seedDemoData = true,
      super(executor ?? _open());

  final bool _seedDemoData;

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      // SQLite ignores foreign keys unless this is on.
      await customStatement('PRAGMA foreign_keys = ON');

      // Only on the very first open, so the user's own changes are never
      // overwritten by the demo data.
      if (details.wasCreated && _seedDemoData) {
        await seed(this, weekStart: mondayOf(DateTime.now()));
      }
    },
  );

  // Opens the real on-device database; tests always pass an in-memory one.
  // coverage:ignore-start
  static QueryExecutor _open() => driftDatabase(
    name: 'shift_planner',
    web: DriftWebOptions(
      sqlite3Wasm: Uri.parse('sqlite3.wasm'),
      driftWorker: Uri.parse('drift_worker.js'),
    ),
  );
  // coverage:ignore-end
}
