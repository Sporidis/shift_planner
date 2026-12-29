import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/features/auth/domain/entities/session.dart';

/// The current session, or `null` when nobody is signed in.
final authProvider = NotifierProvider<AuthNotifier, Session?>(AuthNotifier.new);

/// Who is signed in. The sign-in screen checks the email and password
/// (with SignIn) and hands the session over here.
class AuthNotifier extends Notifier<Session?> {
  @override
  Session? build() => null;

  // A named action, like signOut: callers say what happens, not which
  // field changes. A setter would read as `auth.session = ...`.
  // ignore: use_setters_to_change_properties
  void signIn(Session session) => state = session;
  void signInAsManager() => signIn(const Session.manager());
  void signInAsEmployee(String personId) => signIn(Session.employee(personId));
  void signOut() => state = null;
}
