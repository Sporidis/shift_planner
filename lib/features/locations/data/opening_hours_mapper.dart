import 'package:shift_planner/core/database/app_database.dart';
import 'package:shift_planner/features/locations/domain/entities/opening_hours.dart';

/// A database row as domain [OpeningHours].
OpeningHours openingHoursFromRow(OpeningHoursRow row) => OpeningHours(
  locationId: row.locationId,
  weekday: row.weekday,
  opensAt: Duration(minutes: row.opensAtMinutes),
  closesAt: Duration(minutes: row.closesAtMinutes),
);

/// [OpeningHours] as the values to insert or update in the database.
OpeningHoursTableCompanion openingHoursToCompanion(OpeningHours hours) =>
    OpeningHoursTableCompanion.insert(
      locationId: hours.locationId,
      weekday: hours.weekday,
      opensAtMinutes: hours.opensAt.inMinutes,
      closesAtMinutes: hours.closesAt.inMinutes,
    );
