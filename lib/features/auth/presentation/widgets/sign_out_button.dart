import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shift_planner/features/auth/presentation/providers/auth_provider.dart';

/// Signs out. The router notices and sends the user to the login page.
class SignOutButton extends ConsumerWidget {
  const new({super.key = signOutButtonKey});

  /// For tests: find the button without depending on its icon or tooltip.
  static const signOutButtonKey = Key('sign-out');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: 'Sign out',
      icon: const Icon(Icons.logout),
      onPressed: () => ref.read(authProvider.notifier).signOut(),
    );
  }
}
