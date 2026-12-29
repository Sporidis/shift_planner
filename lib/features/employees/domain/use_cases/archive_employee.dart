import 'package:meta/meta.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/core/use_case.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/domain/repositories/person_repository.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/domain/repositories/location_repository.dart';

/// Takes someone off the staff: they stay in old weeks with their shifts,
/// but are no longer planned. Whatever they led is left without a lead.
///
/// Gives back what is needed to undo it, for RestoreEmployee.
final class ArchiveEmployee
    implements UseCase<ArchiveEmployeeInput, ArchivedEmployee> {
  const new({required this.people, required this.locations, required this.now});

  final PersonRepository people;
  final LocationRepository locations;

  /// The time to archive at. A parameter, so tests can pass a fixed one.
  final DateTime Function() now;

  /// Archives the person first, the thing that was asked; then clears
  /// the leads they had. Stops at the first failure.
  @override
  Future<Result<ArchivedEmployee>> call(ArchiveEmployeeInput input) async {
    final person = input.person;
    final at = now();

    if (await people.archive(person.id, at) case Err(:final failure)) {
      return Err(failure);
    }

    final ledLocationIds = [
      for (final location in input.locations)
        if (location.personInChargeId == person.id) location.id,
    ];
    for (final locationId in ledLocationIds) {
      final result = await locations.setLead(locationId, null);
      if (result case Err(:final failure)) return Err(failure);
    }

    return Ok(
      ArchivedEmployee(person.archive(at), ledLocationIds: ledLocationIds),
    );
  }
}

/// What [ArchiveEmployee] needs.
@immutable
final class ArchiveEmployeeInput {
  const new(this.person, {required this.locations});

  final Person person;

  /// Every location as it is now, with its lead: to see what they led.
  final List<Location> locations;
}

/// Someone just archived, and what they led until then: enough to undo
/// it.
@immutable
final class ArchivedEmployee {
  const new(this.person, {required this.ledLocationIds});

  /// The person as archived.
  final Person person;

  /// The ids of the locations they led until they were archived.
  final List<String> ledLocationIds;
}
