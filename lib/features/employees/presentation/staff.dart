import 'package:shift_planner/features/employees/domain/entities/person.dart';
import 'package:shift_planner/features/employees/presentation/employee_draft.dart';
import 'package:shift_planner/features/locations/domain/entities/location.dart';
import 'package:shift_planner/features/locations/domain/location_order.dart';

/// Which people the employees page lists.
enum StaffList { active, archived }

/// The people and locations, looked up the ways the employees page needs
/// them.
final class Staff {
  new(this.people, this.locations, {required this._scheduledHours});

  final List<Person> people;
  final List<Location> locations;

  /// Hours planned in the shown week, by person id; `null` while that week
  /// loads.
  final Map<String, double>? _scheduledHours;

  /// The hours [person] is planned in the shown week: 0 when they have no
  /// shifts in it, `null` while it loads.
  double? hoursOf(Person person) {
    final scheduledHours = _scheduledHours;
    return scheduledHours == null ? null : scheduledHours[person.id] ?? 0;
  }

  late final Map<String, Person> peopleById = {
    for (final person in people) person.id: person,
  };

  late final Map<String, Location> locationsById = {
    for (final location in locations) location.id: location,
  };

  /// Who still works here.
  late final List<Person> active = [
    for (final person in people)
      if (person.isActive) person,
  ];

  /// Who was archived: kept in old weeks, but no longer planned.
  late final List<Person> archived = [
    for (final person in people)
      if (!person.isActive) person,
  ];

  /// Shops by name, then the bakehouse, each with its people of [listed]:
  /// the lead first, then by name. A location none of them calls home is
  /// left out.
  List<(Location, List<Person>)> groupsOf(List<Person> listed) => [
    for (final location in locationsInOrder(locations))
      if (_peopleAt(location, listed) case final people when people.isNotEmpty)
        (location, people),
  ];

  List<Person> _peopleAt(Location location, List<Person> listed) =>
      listed.where((person) => person.homeLocationId == location.id).toList()
        ..sort((first, second) {
          if (leads(first) != leads(second)) return leads(first) ? -1 : 1;
          return first.fullName.compareTo(second.fullName);
        });

  /// Whether [person] leads their home location.
  bool leads(Person person) =>
      locationsById[person.homeLocationId]?.personInChargeId == person.id;

  /// An empty form, at home in the first shop.
  EmployeeDraft newEmployee() => EmployeeDraft(
    homeLocationId: locationsInOrder(locations).firstOrNull?.id ?? '',
  );

  /// The form for [person], to edit them.
  EmployeeDraft draftOf(Person person) =>
      EmployeeDraft.of(person, isLead: leads(person));
}
