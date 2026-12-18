import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/features/auth/domain/entities/session.dart';

/// The current session, or `null` when nobody is signed in.
final authProvider = NotifierProvider<AuthNotifier, Session?>(AuthNotifier.new);

/// Demo sign-in: no passwords yet, just pick who you are.
class AuthNotifier extends Notifier<Session?> {
  @override
  Session? build() => null;

  void signInAsManager() => state = const Session.manager();
  void signInAsEmployee(String personId) => state = Session.employee(personId);
  void signOut() => state = null;
}
