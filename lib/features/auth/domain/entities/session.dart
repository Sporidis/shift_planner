import 'package:meta/meta.dart';

enum Role { manager, employee }

@immutable
final class Session {
  const new manager() : role = Role.manager, personId = null;

  const new employee(String this.personId) : role = Role.employee;

  final Role role;

  ///  The signed-in employee, so My shifts knows whose shifts to show.
  /// `null` for the manager.
  final String? personId;
}
