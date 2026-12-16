import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/features/locations/domain/entities/closure.dart';

/// A database row as a domain [Closure].
Closure closureFromRow(ClosureRow row) =>
    Closure(locationId: row.locationId, date: row.date, reason: row.reason);

/// A [Closure] as the values to insert or update in the database.
ClosuresCompanion closureToCompanion(Closure closure) =>
    ClosuresCompanion.insert(
      locationId: closure.locationId,
      date: closure.date,
      reason: closure.reason,
    );
