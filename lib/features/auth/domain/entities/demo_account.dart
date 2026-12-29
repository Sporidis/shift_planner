import 'package:meta/meta.dart';
import 'package:shift_planner/features/auth/domain/entities/session.dart';

/// One account to try the app with. No real accounts yet: V1 runs on the
/// device, with the seed data's people.
@immutable
final class DemoAccount {
  const new({
    required this.name,
    required this.fullName,
    required this.roleLabel,
    required this.email,
    required this.password,
    required this.session,
  });

  /// "Sarah", as shown on the sign-in screen.
  final String name;

  /// "Sarah Claes", as shown in the sidebar once signed in.
  final String fullName;

  /// "Manager", "Lead of Gent" or "Employee".
  final String roleLabel;
  final String email;
  final String password;

  /// What signing in with it gives.
  final Session session;
}
