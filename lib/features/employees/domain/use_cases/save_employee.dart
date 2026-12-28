import 'package:meta/meta.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/core/use_case.dart';
import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/domain/repositories/person_repository.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/domain/repositories/location_repository.dart';

/// Puts an employee from the employee dialog into the app: their details,
/// a real id when they are new, and whether they lead their shop.
final class SaveEmployee implements UseCase<SaveEmployeeInput, Person> {
  const new({
    required this.people,
    required this.locations,
    required this.newId,
  });

  final PersonRepository people;
  final LocationRepository locations;

  /// Makes the id of a new employee. A parameter, so tests can pass a fixed
  /// one instead of a random uuid.
  final String Function() newId;

  /// Saves the person first (a lead must exist before a shop can point at
  /// them), then fixes who leads what: their home shop when they are to
  /// lead it (never as a student), and no other location. Making them lead
  /// replaces whoever led that shop before. Gives back the person as saved,
  /// or the first failure.
  @override
  Future<Result<Person>> call(SaveEmployeeInput input) async {
    final person = input.isNew
        ? input.person.copyWith(id: newId())
        : input.person;

    if (await people.save(person) case Err(:final failure)) {
      return Err(failure);
    }

    for (final location in input.locations) {
      final isLead = location.personInChargeId == person.id;
      final shouldLead =
          input.makeLead &&
          !person.isStudent &&
          location.isShop &&
          location.id == person.homeLocationId;
      if (isLead == shouldLead) continue;

      final newLeadId = shouldLead ? person.id : null;
      final result = await locations.setLead(location.id, newLeadId);
      if (result case Err(:final failure)) return Err(failure);
    }
    return Ok(person);
  }
}

/// What [SaveEmployee] needs.
@immutable
final class SaveEmployeeInput {
  const new(
    this.person, {
    required this.isNew,
    required this.makeLead,
    required this.locations,
  });

  /// The employee as filled in.
  final Person person;

  /// A new employee gets a real id; an existing one keeps their own.
  final bool isNew;

  /// Whether they are to lead their home shop. Ignored for the bakehouse,
  /// which has no lead, and for a student, who can't lead.
  final bool makeLead;

  /// Every location as it is now, with its current lead: to see what
  /// changes.
  final List<Location> locations;
}
