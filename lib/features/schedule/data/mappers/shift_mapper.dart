import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/features/schedule/domain/entities/shift.dart';

/// A database row as a domain [Shift].
Shift shiftFromRow(ShiftRow row) => Shift(
  id: row.id,
  personId: row.personId,
  locationId: row.locationId,
  start: row.start,
  end: row.end,
);

/// A [Shift] as the values to insert or update in the database.
ShiftsCompanion shiftToCompanion(Shift shift) => ShiftsCompanion.insert(
  id: shift.id,
  personId: shift.personId,
  locationId: shift.locationId,
  start: shift.start,
  end: shift.end,
);
