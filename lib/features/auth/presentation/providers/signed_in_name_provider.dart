import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/features/auth/data/demo_accounts.dart';
import 'package:shift_planner/features/auth/presentation/providers/auth_provider.dart';

/// The full name of whoever is signed in, e.g. "Sarah Claes"; `null` when
/// nobody is. From the demo account that opened the session.
final signedInNameProvider = Provider<String?>((ref) {
  final session = ref.watch(authProvider);
  if (session == null) return null;
  return demoAccounts
      .where((account) => account.session == session)
      .firstOrNull
      ?.fullName;
});
