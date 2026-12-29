import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shift_planner/core/result.dart';
import 'package:shift_planner/features/auth/data/demo_accounts.dart';
import 'package:shift_planner/features/auth/domain/entities/session.dart';
import 'package:shift_planner/features/auth/domain/use_cases/sign_in.dart';

void main() {
  const signIn = SignIn(accounts: demoAccounts);

  Future<Result<Session>> signInWith(String email, String password) =>
      signIn(SignInInput(email: email, password: password));

  test('opens the manager, lead and employee demo accounts', () async {
    expect(
      await signInWith('sarah@dekorenaar.be', demoPassword),
      const Ok(Session.manager()),
    );
    expect(
      await signInWith('tom@dekorenaar.be', demoPassword),
      const Ok(Session.lead('tom')),
    );
    expect(
      await signInWith('lien@dekorenaar.be', demoPassword),
      const Ok(Session.employee('lien')),
    );
  });

  test("doesn't mind the email's case or spaces around it", () async {
    expect(
      await signInWith('  Sarah@DeKorenaar.be ', demoPassword),
      const Ok(Session.manager()),
    );
  });

  test('refuses a wrong password', () async {
    expect(
      await signInWith('sarah@dekorenaar.be', 'bakkerij'),
      const Err<Session>(WrongCredentials()),
    );
  });

  test('refuses an unknown email the same way', () async {
    expect(
      await signInWith('nobody@dekorenaar.be', demoPassword),
      const Err<Session>(WrongCredentials()),
    );
  });

  test('minds the case of the password', () async {
    expect(
      await signInWith('sarah@dekorenaar.be', 'Bakkerij123'),
      const Err<Session>(WrongCredentials()),
    );
  });

  test('takes its time to answer, like a server', () async {
    var answered = false;
    final answer = const SignIn(
      accounts: demoAccounts,
      delay: Duration(milliseconds: 20),
    )(const SignInInput(email: 'sarah@dekorenaar.be', password: demoPassword));
    unawaited(answer.then((_) => answered = true));

    // A moment later it is still working: the screen can show it.
    await Future<void>.delayed(Duration.zero);
    expect(answered, isFalse);

    expect(await answer, const Ok(Session.manager()));
  });
}
