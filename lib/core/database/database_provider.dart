import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/core/database/app_database.dart';

/// The app's one database, closed when the app's [ProviderContainer] is
/// disposed.
///
/// Tests always override it with an in-memory database (see
/// `test/helpers/test_container.dart`), so this factory, which opens the
/// real on-device database (with demo data), only runs in the app.
// coverage:ignore-start
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.demo();
  ref.onDispose(db.close);
  return db;
});
// coverage:ignore-end
