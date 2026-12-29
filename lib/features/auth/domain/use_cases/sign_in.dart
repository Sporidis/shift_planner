import 'package:meta/meta.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/core/use_case.dart';
import 'package:shift_planner/features/auth/domain/entities/demo_account.dart';
import 'package:shift_planner/features/auth/domain/entities/session.dart';

/// Checks an email and password against the demo accounts, and gives the
/// session they open.
///
/// Takes [delay] before it answers, as a real server would: so the sign-in
/// screen's loading state is seen, and tested, now already.
final class SignIn implements UseCase<SignInInput, Session> {
  const new({required this.accounts, this.delay = Duration.zero});

  final List<DemoAccount> accounts;
  final Duration delay;

  /// The session of the account with that email and password, or
  /// [WrongCredentials] when there is none: the same for an unknown email
  /// and a wrong password. The email's case and spaces around it don't
  /// matter; the password's do.
  @override
  Future<Result<Session>> call(SignInInput input) async {
    await Future<void>.delayed(delay);

    final email = input.email.trim().toLowerCase();
    final account = accounts
        .where(
          (account) =>
              account.email == email && account.password == input.password,
        )
        .firstOrNull;
    return account == null
        ? const Err(WrongCredentials())
        : Ok(account.session);
  }
}

/// What [SignIn] needs.
@immutable
final class SignInInput {
  const new({required this.email, required this.password});

  final String email;
  final String password;
}
