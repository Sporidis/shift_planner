import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/core/database/database_provider.dart';

import 'test_database.dart';

/// A [ProviderContainer] whose database is a fresh in-memory one.
///
/// Both are cleaned up automatically after the test.
({ProviderContainer container, AppDatabase db}) createTestContainer() {
  final db = openTestDatabase();
  final container = ProviderContainer(
    overrides: [appDatabaseProvider.overrideWithValue(db)],
  );
  addTearDown(() async {
    container.dispose();
    await db.close();
  });
  return (container: container, db: db);
}

extension ListenFuture on ProviderContainer {
  /// The first value of [provider], read while something listens to it.
  ///
  /// Riverpod 3 pauses providers that nobody listens to, and a paused
  /// stream never emits: a plain `read(provider.future)` can wait forever.
  Future<T> listenFuture<T>(ProviderListenable<Future<T>> provider) =>
      listen(provider, (_, _) {}).read();
}
