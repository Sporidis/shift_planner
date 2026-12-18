import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'package:shift_planner/core/database/tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Locations, People, OpeningHoursTable, Closures, Shifts, Absences],
)
class AppDatabase extends _$AppDatabase {
  /// Pass an executor in tests (`NativeDatabase.memory()`).
  new([QueryExecutor? executor]) : super(executor ?? _open());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      // SQLite ignores foreign keys unless this is on.
      await customStatement('PRAGMA foreign_keys = ON');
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
