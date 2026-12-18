import 'package:drift/drift.dart';
import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/features/schedule/domain/entities/absence.dart';

/// A database row as a domain [Absence].
///
/// Throws an [ArgumentError] when the stored absence type is unknown.
Absence absenceFromRow(AbsenceRow row) => Absence(
  id: row.id,
  personId: row.personId,
  start: row.start,
  end: row.end,
  type: AbsenceType.values.byName(row.type),
  reason: row.reason,
);

/// An [Absence] as the values to insert or update in the database.
///
/// `reason` is always written, also when null, so saving after
/// `withoutReason()` clears it.
AbsencesCompanion absenceToCompanion(Absence absence) =>
    AbsencesCompanion.insert(
      id: absence.id,
      personId: absence.personId,
      start: absence.start,
      end: absence.end,
      type: absence.type.name,
      reason: Value(absence.reason),
    );
