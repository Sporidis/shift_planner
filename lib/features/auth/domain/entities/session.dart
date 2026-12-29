import 'package:meta/meta.dart';

/// What someone may do: the manager plans everything, a lead plans their
/// shop, an employee sees their own shifts.
enum Role { manager, lead, employee }

@immutable
final class Session {
  const new manager() : role = Role.manager, personId = null;

  /// A shop's lead: plans like the manager. Limiting them to their own
  /// shop comes later.
  const new lead(String this.personId) : role = Role.lead;

  const new employee(String this.personId) : role = Role.employee;

  final Role role;

  /// The signed-in person, so My shifts knows whose shifts to show.
  /// `null` for the manager, who is the owner and plans no shifts of her
  /// own.
  final String? personId;

  @override
  bool operator ==(Object other) =>
      other is Session && other.role == role && other.personId == personId;

  @override
  int get hashCode => Object.hash(role, personId);

  @override
  String toString() => 'Session($role, $personId)';
}
