import 'package:meta/meta.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/core/use_case.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/domain/repositories/person_repository.dart';
import 'package:shift_planner/features/employees/domain/use_cases/archive_employee.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/domain/repositories/location_repository.dart';

/// Brings an archived person back onto the staff, and back as lead of
/// what they led, where nobody took over in the meantime.
final class RestoreEmployee implements UseCase<RestoreEmployeeInput, Person> {
  const new({required this.people, required this.locations});

  final PersonRepository people;
  final LocationRepository locations;

  @override
  Future<Result<Person>> call(RestoreEmployeeInput input) async {
    final person = input.archived.person;

    if (await people.restore(person.id) case Err(:final failure)) {
      return Err(failure);
    }

    for (final location in input.locations) {
      final wasTheirs = input.archived.ledLocationIds.contains(location.id);
      // Someone else leads it by now: that stays.
      if (!wasTheirs || location.personInChargeId != null) continue;

      final result = await locations.setLead(location.id, person.id);
      if (result case Err(:final failure)) return Err(failure);
    }

    return Ok(person.restore());
  }
}

/// What [RestoreEmployee] needs.
@immutable
final class RestoreEmployeeInput {
  const new(this.archived, {required this.locations});

  /// Who to bring back, and what they led: from [ArchiveEmployee], or
  /// [ArchivedEmployee.ledLocationIds] empty for someone archived longer
  /// ago.
  final ArchivedEmployee archived;

  /// Every location as it is now, with its lead.
  final List<Location> locations;
}
