import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/features/auth/data/demo_accounts.dart';
import 'package:shift_planner/features/auth/domain/use_cases/sign_in.dart';

/// Signs in against the demo accounts, in about the time a server takes.
final signInProvider = Provider<SignIn>(
  (ref) =>
      const SignIn(accounts: demoAccounts, delay: Duration(milliseconds: 800)),
);
